// Apply a process timeout when checking a new implementation. Timed retry loops contain no instrumentation.
#include "bring/buffers/spsc/record_banked_spsc_byte_ring.hpp"
#include "../../comparisons/broadcast_harness.hpp"
#include "../byte_workload.hpp"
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
using Record = bring::RecordBankedSpscByteRing<capacity, segments, 8, 8>;
using Cached = bring::CachedRecordBankedSpscByteRing<capacity, segments, 8, 8>;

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
    bool writer_plus_one = false;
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
            c.writer_plus_one = value == "writer+1";
            c.padding = c.writer_plus_one ? 0 : number(value);
        }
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
        throw std::invalid_argument("require positive --items and supported --reader-padding 0 or 16");
    if (c.writer_plus_one && (c.trace != "small" || !reader_padding_supported))
        throw std::invalid_argument("--reader-padding writer+1 requires --trace small and instruction padding support");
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

template <class Queue, bool Validate, unsigned Padding>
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
        warm_valid = consume<Validate, Padding>(endpoints.reader, sizes, 0, c.warmup);
        warm_done.arrive_and_wait();
        valid = consume<Validate, Padding>(endpoints.reader, sizes, c.warmup, c.items);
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
              << "{\"policy\":\"" << c.policy << "\",\"trace\":\"" << c.trace << "\",\"reader_padding\":" << Padding
              << ",\"reader_padding_mode\":\"" << (c.writer_plus_one ? "writer+1" : "fixed") << '"';
    if (c.writer_plus_one)
        std::cout << ",\"reader_padding_source\":\"reference-clang-22.1.8-x86_64-thinlto\"";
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

// The writer+1 counts are calibrated on the four-byte steady success path of
// the documented x86-64 ThinLTO build. Other toolchains require a new audit.
template <class Queue, unsigned MatchedNops> int compare(const Config &c, const Trace &sizes)
{
    if (c.capacity_probe)
    {
        probe_capacity<Queue>(c, sizes);
        return 0;
    }
    if (c.writer_plus_one)
        return c.validate ? run<Queue, true, MatchedNops>(c, sizes) : run<Queue, false, MatchedNops>(c, sizes);
    if (c.validate)
        return c.padding ? run<Queue, true, 16>(c, sizes) : run<Queue, true, 0>(c, sizes);
    return c.padding ? run<Queue, false, 16>(c, sizes) : run<Queue, false, 0>(c, sizes);
}
} // namespace

int main(int argc, char **argv)
{
    if (argc == 2 && std::string_view(argv[1]) == "--help")
    {
        std::cout << "Options: --policy record|cached|aeron|quill --trace small|mixed|alias"
                     " --reader-padding 0|16|writer+1 --items N --warmup N"
                     " --writer-cpu ID --reader-cpu ID --validate --capacity-probe\n"
                     "writer+1 reuses per-policy NOP counts from the reference Clang 22.1.8 x86-64"
                     " ThinLTO build for four-byte records. Audit this executable to verify its counts.\n";
        return 0;
    }
    try
    {
        const auto c = parse(argc, argv);
        const auto sizes = frame_sizes(c.trace);
        if (c.policy == "record")
            return compare<Record, 11>(c, sizes);
        if (c.policy == "cached")
            return compare<Cached, 9>(c, sizes);
#ifdef BRING_HAS_AERON_BYTE_RING
        if (c.policy == "aeron")
            return compare<byte_bench::AeronByteRing<capacity>, 49>(c, sizes);
#endif
#ifdef BRING_HAS_QUILL_BYTE_RING
        if (c.policy == "quill")
            return compare<byte_bench::QuillByteRing<capacity>, 1>(c, sizes);
#endif
        throw std::invalid_argument("unknown or disabled --policy: " + std::string(c.policy));
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << '\n';
        return 2;
    }
}
