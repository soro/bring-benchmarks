// Apply a process timeout when checking a new implementation. Timed retry loops contain no instrumentation.
#include "bring/buffers/spsc/record_banked_spsc_byte_ring.hpp"
#include "../../comparisons/broadcast_harness.hpp"
#include "../byte_calibration.hpp"
#ifdef BRING_HAS_AERON_BYTE_RING
#include "../../comparisons/aeron_byte_ring.hpp"
#endif
#ifdef BRING_HAS_QUILL_BYTE_RING
#include "../../comparisons/quill_byte_ring.hpp"
#endif

#include <algorithm>
#include <barrier>
#include <charconv>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include <exception>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <latch>
#include <optional>
#include <utility>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <thread>

namespace
{
using broadcast_bench::Clock;
using byte_workload::consume;
using byte_workload::frame_sizes;
using byte_workload::produce;
using byte_workload::Trace;
constexpr std::size_t capacity = 1 << 20;
constexpr std::size_t segments = 4;
// Compare the address policies with the library's default record banking.
using Record = bring::RecordBankedSpscByteRing<capacity, segments>;
using Cached = bring::CachedRecordBankedSpscByteRing<capacity, segments>;

struct Config
{
    std::string_view policy = "record";
    std::string_view trace = "small";
    std::uint64_t items = 4'194'304;
    std::uint64_t warmup = 524'288;
    unsigned padding = 0;
    int writer_cpu = -1;
    int reader_cpu = -1;
    bool validate = false;
    bool capacity_probe = false;
    bool scheduled = false;
    bool uniform_padding = false;
    bool copy_correction = false;
    bool calibration_probe = false;
    unsigned probe_first = 16;
    std::optional<byte_calibration::Schedule> schedule;
};

unsigned number(std::string_view value)
{
    unsigned n = 0;
    const auto [end, error] = std::from_chars(value.data(), value.data() + value.size(), n);
    if (error != std::errc{} || end != value.data() + value.size() || n > 1'000'000'000)
        throw std::invalid_argument("expected an integer between 0 and 1000000000");
    return n;
}

std::string physical_core(int cpu)
{
    std::ifstream file("/sys/devices/system/cpu/cpu" + std::to_string(cpu) + "/topology/thread_siblings_list");
    std::string siblings;
    if (!(file >> siblings))
        throw std::invalid_argument("explicit CPU placement requires readable Linux topology");
    return siblings;
}

Config parse(int argc, char **argv)
{
    Config c;
    for (int i = 1; i < argc; ++i)
    {
        const std::string_view option = argv[i];
        if (option == "--calibration-probe")
        {
            c.calibration_probe = true;
            continue;
        }
        if (option == "--uniform-padding")
        {
            c.uniform_padding = true;
            continue;
        }
        if (option == "--copy-class-correction")
        {
            c.copy_correction = true;
            continue;
        }
        if (option == "--capacity-probe")
        {
            c.capacity_probe = true;
            continue;
        }
        if (option == "--validate")
        {
            c.validate = true;
            continue;
        }
        if (++i == argc)
            throw std::invalid_argument("missing value for " + std::string(option));
        const std::string_view value = argv[i];
        if (option == "--policy")
            c.policy = value;
        else if (option == "--trace")
            c.trace = value;
        else if (option == "--reader-padding")
        {
            if (value == "writer+1")
                throw std::invalid_argument("writer+1 requires a verified calibration; use run_spsc_byte_comparison.py");
            c.scheduled = value == "schedule";
            c.padding = c.scheduled ? 0 : number(value);
        }
        else if (option == "--padding-schedule")
            c.schedule = byte_calibration::parse_schedule(value);
        else if (option == "--probe-first")
            c.probe_first = number(value);
        else if (option == "--writer-cpu")
            c.writer_cpu = static_cast<int>(number(value));
        else if (option == "--reader-cpu")
            c.reader_cpu = static_cast<int>(number(value));
        else if (option == "--items")
            c.items = number(value);
        else if (option == "--warmup")
            c.warmup = number(value);
        else
            throw std::invalid_argument("unknown option: " + std::string(option));
    }
    if (c.items == 0 || (c.padding != 0 && (c.padding != 16 || !reader_padding_supported)))
        throw std::invalid_argument("require positive --items and --reader-padding 0, 16 or schedule on a supported target");
    if (c.scheduled != c.schedule.has_value() || (c.scheduled && !byte_calibration::supported))
        throw std::invalid_argument("scheduled padding requires --reader-padding schedule and --padding-schedule on x86-64 or AArch64");
    if (c.uniform_padding && (!c.schedule || c.schedule->front() > 12 || c.copy_correction ||
        !std::ranges::all_of(*c.schedule, [&](unsigned n) { return n == c.schedule->front(); })))
        throw std::invalid_argument("--uniform-padding needs a constant schedule between 0 and 12");
    if (c.copy_correction && (!c.schedule || std::ranges::max(*c.schedule) > byte_calibration::max_nops - 2))
        throw std::invalid_argument("--copy-class-correction needs a padding schedule with headroom for two NOPs");
    if (c.calibration_probe && (c.probe_first < 16 || c.probe_first % 16 || !c.schedule || c.validate || c.capacity_probe))
        throw std::invalid_argument("calibration probes require scheduled timing-mode reads and a --probe-first multiple of 16 >= 16");
    if (!c.capacity_probe &&
        (c.writer_cpu < 0 || c.reader_cpu < 0 || physical_core(c.writer_cpu) == physical_core(c.reader_cpu)))
        throw std::invalid_argument("--writer-cpu and --reader-cpu must select different physical cores");
    return c;
}

// Measure usable backlog for this trace. The consumer stays idle from an empty start.
template <class Queue> void probe_capacity(const Config &c, const Trace &sizes)
{
    auto endpoints = Queue::create();
    std::size_t records = 0, payload = 0;
    for (;;)
    {
        const auto size = sizes[records % sizes.size()];
        if (!endpoints.writer.try_write(size, [](std::span<std::byte> bytes) noexcept {
                std::fill(bytes.begin(), bytes.end(), std::byte{});
            }))
            break;
        payload += size;
        ++records;
        if (payload > capacity)
            throw std::runtime_error("accepted more payload than the logical arena can hold");
    }
    std::cout << "{\"policy\":\"" << c.policy << "\",\"trace\":\"" << c.trace
              << "\",\"capacity_bytes\":" << capacity << ",\"accepted_records\":" << records
              << ",\"accepted_payload_bytes\":" << payload << "}\n";
}

// A four-byte reader can be within a few instructions of its writer before
// padding. These specializations avoid a phase lookup and indirect jump.
template <bool Validate, class Reader>
auto uniform_kernel(const Config &c)
{
    using Kernel = decltype(&consume<Validate, 0, Reader>);
    static constexpr auto kernels = []<std::size_t... N>(std::index_sequence<N...>) {
        return std::array<Kernel, sizeof...(N)>{&byte_calibration::consume_constant<Validate, N, Reader>...};
    }(std::make_index_sequence<13>{});
    return c.uniform_padding ? kernels[c.schedule->front()] : Kernel{};
}

void report_padding(const Config &c)
{
    if (!c.schedule)
    {
        std::cout << ",\"reader_padding_mode\":\"fixed\",\"reader_padding\":" << c.padding;
        return;
    }
    std::cout << ",\"reader_padding_mode\":\"schedule\",\"reader_padding\":null,\"reader_padding_basis\":\""
              << (c.uniform_padding ? "explicit-uniform-schedule" : "explicit-phase-schedule")
              << "\",\"reader_padding_by_phase\":[" << c.schedule->front();
    for (std::size_t i = 1; i < c.schedule->size(); ++i)
        std::cout << ',' << (*c.schedule)[i];
    std::cout << "],\"copy_class_correction\":" << c.copy_correction
              << ",\"libc_memcpy_offset\":" << byte_calibration::memcpy_offset();
}

template <class Queue, bool Validate>
int run(const Config &c, const Trace &sizes)
{
    broadcast_bench::AffinityScope affinity({c.writer_cpu, c.reader_cpu});
    auto endpoints = Queue::create();
    Clock::time_point start, reader_finish;
    std::barrier warm_done(2, [&]() noexcept { start = Clock::now(); });
    std::latch reader_pinned(1);
    std::exception_ptr pin_error;
    bool warm_valid = false, valid = false;
    std::jthread reader([&] {
        try
        {
            broadcast_bench::pin(c.reader_cpu);
        }
        catch (...)
        {
            pin_error = std::current_exception();
            reader_pinned.count_down();
            return;
        }
        reader_pinned.count_down();
        auto &reader = endpoints.reader;
        using Reader = std::remove_reference_t<decltype(reader)>;
        auto measure = [&](auto kernel, const auto &...extra) {
            warm_valid = kernel(reader, sizes, 0, c.warmup, extra...);
            warm_done.arrive_and_wait();
            valid = kernel(reader, sizes, c.warmup, c.items, extra...);
        };
        if (auto kernel = uniform_kernel<Validate, Reader>(c))
            measure(kernel);
        else if (c.schedule && c.copy_correction)
            measure(&byte_calibration::consume<Validate, true, Reader>, *c.schedule);
        else if (c.schedule)
            measure(&byte_calibration::consume<Validate, false, Reader>, *c.schedule);
        else if (c.padding)
            measure(&consume<Validate, 16, Reader>);
        else
            measure(&consume<Validate, 0, Reader>);
        reader_finish = Clock::now();
    });
    reader_pinned.wait();
    if (pin_error)
        std::rethrow_exception(pin_error);
    produce(endpoints.writer, sizes, 0, c.warmup);
    warm_done.arrive_and_wait();
    produce(endpoints.writer, sizes, c.warmup, c.items);
    const auto writer_finish = Clock::now();
    reader.join();

    const auto ns = std::chrono::duration<double, std::nano>(std::max(reader_finish, writer_finish) - start).count();
    const auto payload_bytes = byte_workload::payload_bytes(sizes, c.warmup, c.items);
    std::cout << std::setprecision(10) << std::boolalpha
              << "{\"policy\":\"" << c.policy << "\",\"trace\":\"" << c.trace << '"';
    report_padding(c);
    std::cout << ",\"items\":" << c.items << ",\"warmup\":" << c.warmup << ",\"payload_bytes\":" << payload_bytes
              << ",\"capacity_bytes\":" << capacity;
    if constexpr (requires { Queue::segment_size; })
        std::cout << ",\"segments\":" << capacity / Queue::segment_size;
    std::cout << ",\"writer_cpu\":" << c.writer_cpu
              << ",\"reader_cpu\":" << c.reader_cpu << ",\"ns_per_item\":" << ns / c.items
              << ",\"payload_bytes_per_second\":" << payload_bytes / ns * 1e9 << ",\"validation\":" << Validate
              << ",\"valid\":" << (warm_valid && valid) << "}\n";
    return warm_valid && valid ? 0 : 1;
}

template <class Queue> int compare(const Config &c, const Trace &sizes)
{
    if (c.capacity_probe)
    {
        probe_capacity<Queue>(c, sizes);
        return 0;
    }
    if (c.calibration_probe)
    {
        broadcast_bench::AffinityScope affinity({c.writer_cpu, c.reader_cpu});
        auto endpoints = Queue::create();
        const auto result = byte_calibration::probe<0>(endpoints.writer, endpoints.reader, sizes, c.probe_first,
            &*c.schedule, c.copy_correction, uniform_kernel<false, decltype(endpoints.reader)>(c));
        std::cout << std::boolalpha << "{\"calibration_probe\":true,\"policy\":\"" << c.policy
                  << "\",\"trace\":\"" << c.trace << "\",\"probe_first\":" << c.probe_first
                  << ",\"valid\":" << result.valid << ",\"writer_function_ip\":" << result.writer_function
                  << ",\"reader_function_ip\":" << result.reader_function << ",\"marker_ip\":" << result.marker_function;
        report_padding(c);
        std::cout << "}\n";
        return result.valid ? 0 : 1;
    }
    return c.validate ? run<Queue, true>(c, sizes) : run<Queue, false>(c, sizes);
}
} // namespace

int main(int argc, char **argv)
{
    if (argc == 2 && std::string_view(argv[1]) == "--help")
    {
        std::cout << "Options: --policy record|cached|aeron|quill --trace small|mixed|alias"
                     " --reader-padding 0|16|schedule [--padding-schedule N[,N...]] --items N --warmup N"
                     " --writer-cpu ID --reader-cpu ID --validate --capacity-probe\n"
                     "Use run_spsc_byte_comparison.py for verified writer+1 runs.\n";
        return 0;
    }
    try
    {
        const auto c = parse(argc, argv);
        const auto sizes = frame_sizes(c.trace);
        if (c.policy == "record")
            return compare<Record>(c, sizes);
        if (c.policy == "cached")
            return compare<Cached>(c, sizes);
#ifdef BRING_HAS_AERON_BYTE_RING
        if (c.policy == "aeron")
            return compare<byte_bench::AeronByteRing<capacity>>(c, sizes);
#endif
#ifdef BRING_HAS_QUILL_BYTE_RING
        if (c.policy == "quill")
            return compare<byte_bench::QuillByteRing<capacity>>(c, sizes);
#endif
        throw std::invalid_argument("unknown or disabled --policy: " + std::string(c.policy));
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << '\n';
        return 2;
    }
}
