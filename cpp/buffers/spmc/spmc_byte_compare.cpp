// Use an external timeout for retry loops so diagnostics do not change their instruction count.
#include "bring/buffers/spmc/inline_header_spmc_byte_ring.hpp"
#include "bring/buffers/spmc/size_weighted_spmc_byte_ring.hpp"
#include "spmc_byte_calibration.hpp"
#include "../../comparisons/broadcast_harness.hpp"
#ifdef BRING_HAS_TANGO_BYTE_RING
#include "../../comparisons/tango_byte_ring.hpp"
#endif

#include <algorithm>
#include <barrier>
#include <bit>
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
#include <stdexcept>
#include <string>
#include <string_view>
#include <thread>
#include <utility>
#include <vector>

extern "C" [[gnu::noinline, gnu::used]] void bring_calibration_marker(unsigned phase)
{
#if defined(__GNUC__) || defined(__clang__)
    asm volatile("" : : "r"(phase) : "memory");
#else
    (void)phase;
#endif
}

namespace
{
using broadcast_bench::Clock;
using byte_workload::Trace;
constexpr std::size_t capacity = 1 << 20;

struct Config
{
    std::string_view policy = "adapt128";
    std::string_view trace = "small";
    std::string_view pad_scope = "all";
    std::vector<int> cpus; // Writer first, then one CPU per reader.
    std::uint64_t items = 4'194'304;
    std::uint64_t warmup = 524'288;
    unsigned reader_padding = 0;
    unsigned segments = 4;
    unsigned tango_depth = 0;
    std::optional<byte_calibration::Schedule> schedule;
    unsigned probe_first = 16;
    bool calibration_probe = false;
    bool copy_class_correction = false;
    bool writer_plus_one = false;
    bool validate = false;
};

// The phase lookup and NOP-sled jump alone can exceed the writer's cost for
// four-byte inline records. Select a straight-line reader before the loop.
constexpr unsigned max_inline_small_padding = 12;

bool uses_inline_small_padding(const Config &c)
{
    return c.schedule && c.policy == "inline" && c.trace == "small";
}

template <bool Validate, class Reader>
auto inline_small_kernel(const Config &c)
{
    using Kernel = decltype(&byte_workload::consume<Validate, 0, true, Reader>);
    using TwoSegments = bring::InlineHeaderSpmcByteRing<capacity, 2>::Reader;
    using FourSegments = bring::InlineHeaderSpmcByteRing<capacity, 4>::Reader;
    if constexpr (std::is_same_v<Reader, TwoSegments> || std::is_same_v<Reader, FourSegments>)
    {
        if (uses_inline_small_padding(c))
        {
            static constexpr auto kernels = []<std::size_t... N>(std::index_sequence<N...>) {
                return std::array<Kernel, sizeof...(N)>{&byte_calibration::consume_constant<Validate, N, Reader>...};
            }(std::make_index_sequence<max_inline_small_padding + 1>{});
            return kernels[c.schedule->front()];
        }
    }
    return Kernel{};
}

unsigned number(std::string_view value)
{
    unsigned n = 0;
    const auto [end, error] = std::from_chars(value.data(), value.data() + value.size(), n);
    if (error != std::errc{} || end != value.data() + value.size() || n > 1'000'000'000)
        throw std::invalid_argument("expected an integer between 0 and 1000000000");
    return n;
}

void require_distinct_cores(const std::vector<int> &cpus)
{
    if (cpus.size() < 2)
        throw std::invalid_argument("--cpus requires a writer and at least one reader");
    std::vector<std::string> seen;
    for (const int cpu : cpus)
    {
        std::ifstream file("/sys/devices/system/cpu/cpu" + std::to_string(cpu) + "/topology/thread_siblings_list");
        std::string siblings;
        if (!(file >> siblings))
            throw std::invalid_argument("CPU placement requires readable Linux topology");
        if (std::ranges::find(seen, siblings) != seen.end())
            throw std::invalid_argument("select a distinct physical core for every endpoint");
        seen.push_back(std::move(siblings));
    }
}

Config parse(int argc, char **argv)
{
    Config c;
    for (int i = 1; i < argc; ++i)
    {
        const std::string_view option = argv[i];
        if (option == "--copy-class-correction")
        {
            c.copy_class_correction = true;
            continue;
        }
        if (option == "--calibration-probe")
        {
            c.calibration_probe = true;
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
        else if (option == "--cpus")
            c.cpus = broadcast_bench::parse_cpus(value);
        else if (option == "--items")
            c.items = number(value);
        else if (option == "--warmup")
            c.warmup = number(value);
        else if (option == "--reader-padding")
        {
            c.writer_plus_one = value == "writer+1";
            c.reader_padding = c.writer_plus_one ? 0 : number(value);
        }
        else if (option == "--padding-schedule")
            c.schedule = byte_calibration::parse_schedule(value);
        else if (option == "--probe-first")
            c.probe_first = number(value);
        else if (option == "--pad-scope")
            c.pad_scope = value;
        else if (option == "--segments")
            c.segments = number(value);
        else if (option == "--tango-depth")
            c.tango_depth = number(value);
        else
            throw std::invalid_argument("unknown option: " + std::string(option));
    }
    if (c.items == 0)
        throw std::invalid_argument("--items must be positive");
    if (c.reader_padding != 0 && (c.reader_padding != 16 || !reader_padding_supported))
        throw std::invalid_argument("--reader-padding must be 0, 16 or writer+1 on a supported target");
    if (c.copy_class_correction && (!c.schedule || std::ranges::max(*c.schedule) > byte_calibration::max_nops - 2))
        throw std::invalid_argument("--copy-class-correction needs --padding-schedule counts no larger than 1022");
    if (c.schedule && (!c.writer_plus_one || !byte_calibration::supported))
        throw std::invalid_argument("--padding-schedule requires --reader-padding writer+1 and x86-64 or AArch64");
    if (uses_inline_small_padding(c) && (c.copy_class_correction || c.schedule->front() > max_inline_small_padding
        || !std::ranges::all_of(*c.schedule, [&](unsigned n) { return n == c.schedule->front(); })))
        throw std::invalid_argument("inline/small needs a uniform padding count between 0 and 12");
    if (c.calibration_probe && (c.cpus.size() != 2 || c.probe_first < 16 || (c.probe_first % 16) || c.validate))
        throw std::invalid_argument("--calibration-probe requires one reader, a --probe-first multiple of 16 >= 16 and timing-mode client code");
    if (c.writer_plus_one && !c.schedule)
        throw std::invalid_argument("--reader-padding writer+1 requires --padding-schedule; generate a calibration "
                                    "with calibrate_spmc_byte_padding.py and use run_spmc_byte_comparison.py");
    if (c.pad_scope != "all" && c.pad_scope != "one")
        throw std::invalid_argument("--pad-scope must be all or one");
    if (c.segments != 2 && c.segments != 4)
        throw std::invalid_argument("--segments must be 2 or 4");
    if (c.tango_depth && (c.policy != "tango" || !std::has_single_bit(c.tango_depth)))
        throw std::invalid_argument("--tango-depth requires Tango and a power-of-two depth");
    require_distinct_cores(c.cpus);
    return c;
}

struct Geometry
{
    std::size_t arena_bytes;
    std::optional<std::size_t> segments, mcache_depth, allocated_bytes;
    const char *tango_publisher = nullptr;
    std::size_t aligned_segment_stride = 0;
};

struct alignas(64) ReaderResult
{
    Clock::time_point finish{};
    std::exception_ptr pin_error;
    bool valid = false;
};

struct Sample
{
    double seconds;
    bool valid;
};

template <bool Validate>
Sample measure(const Config &c, const Trace &sizes, auto &writer, auto &readers)
{
    const auto n = static_cast<std::ptrdiff_t>(readers.size());
    bool cancel_start = false;
    Clock::time_point start;
    std::barrier warm_done(n + 1, [&]() noexcept { start = Clock::now(); });
    std::latch pinned(n), start_warmup(1), all_finished(n + 1);
    std::vector<ReaderResult> results(readers.size());
    std::vector<std::jthread> threads;
    threads.reserve(readers.size());
    // A failed pin or thread launch must release workers already waiting for the start.
    try
    {
        for (std::size_t i = 0; i < readers.size(); ++i)
        {
            threads.emplace_back([&, i] {
                auto &result = results[i];
                try
                {
                    broadcast_bench::pin(c.cpus[i + 1]);
                }
                catch (...)
                {
                    result.pin_error = std::current_exception();
                }
                pinned.count_down();
                start_warmup.wait();
                if (cancel_start)
                    return;
                // Each thread keeps its mutable cursor on its own stack.
                auto reader = std::move(readers[i]);
                auto run = [&]<unsigned Padding>() {
                    const bool warm_valid = byte_workload::consume<Validate, Padding, true>(reader, sizes, 0, c.warmup);
                    warm_done.arrive_and_wait();
                    const bool valid = byte_workload::consume<Validate, Padding, true>(reader, sizes, c.warmup, c.items);
                    result.finish = Clock::now();
                    result.valid = warm_valid && valid;
                };
                if (c.schedule && (c.pad_scope == "all" || i == 0))
                {
                    if (auto kernel = inline_small_kernel<Validate, decltype(reader)>(c))
                    {
                        const auto warm_valid = kernel(reader, sizes, 0, c.warmup);
                        warm_done.arrive_and_wait();
                        const auto valid = kernel(reader, sizes, c.warmup, c.items);
                        result.finish = Clock::now();
                        result.valid = warm_valid && valid;
                    }
                    else
                    {
                        const auto scheduled = [&]<bool CorrectCopy>() {
                            const auto warm_valid = byte_calibration::consume<Validate,CorrectCopy>(reader, sizes, 0, c.warmup, *c.schedule);
                            warm_done.arrive_and_wait();
                            const auto valid = byte_calibration::consume<Validate,CorrectCopy>(reader, sizes, c.warmup, c.items, *c.schedule);
                            result.finish = Clock::now();
                            result.valid = warm_valid && valid;
                        };
                        if (c.copy_class_correction) scheduled.template operator()<true>();
                        else scheduled.template operator()<false>();
                    }
                }
                else if (!c.reader_padding || (c.pad_scope == "one" && i != 0))
                    run.template operator()<0>();
                else
                    run.template operator()<16>();
                // Keep every subscriber registered through the last delivery.
                all_finished.arrive_and_wait();
            });
        }
        pinned.wait();
        for (const auto &result : results)
            if (result.pin_error)
                std::rethrow_exception(result.pin_error);
    }
    catch (...)
    {
        cancel_start = true;
        start_warmup.count_down();
        throw;
    }
    start_warmup.count_down();
    byte_workload::produce<true>(writer, sizes, 0, c.warmup);
    warm_done.arrive_and_wait();
    byte_workload::produce<true>(writer, sizes, c.warmup, c.items);
    auto finish = Clock::now();
    all_finished.arrive_and_wait();
    bool valid = true;
    for (const auto &result : results)
    {
        finish = std::max(finish, result.finish);
        valid &= result.valid;
    }
    return {std::chrono::duration<double>(finish - start).count(), valid};
}

std::string json_number(std::optional<std::size_t> value)
{
    return value ? std::to_string(*value) : "null";
}

void report_padding(const Config &c)
{
    std::cout << ",\"reader_padding\":";
    if (c.schedule)
        std::cout << "null";
    else
        std::cout << c.reader_padding;
    std::cout << ",\"reader_padding_mode\":\"" << (c.writer_plus_one ? "writer+1" : "fixed") << '"';
    if (c.schedule)
    {
        if (uses_inline_small_padding(c))
            std::cout << ",\"reader_padding_basis\":\"explicit-uniform-schedule\",\"reader_padding_by_phase\":[" << c.schedule->front();
        else
            std::cout << ",\"reader_padding_basis\":\"explicit-phase-schedule\",\"reader_padding_by_phase\":[" << c.schedule->front();
        for (std::size_t i = 1; i < c.schedule->size(); ++i)
            std::cout << ',' << (*c.schedule)[i];
        std::cout << ']' << ",\"copy_class_correction\":" << c.copy_class_correction
                  << ",\"libc_memcpy_offset\":" << byte_calibration::memcpy_offset();
    }
}

int report(const Config &c, const Trace &sizes, Geometry geometry, Sample sample)
{
    const auto payload_bytes = byte_workload::payload_bytes(sizes, c.warmup, c.items);
    const auto readers = c.cpus.size() - 1;
    const double rate = c.items / sample.seconds;
    std::cout << std::setprecision(12) << std::boolalpha
              << "{\"policy\":\"" << c.policy << "\",\"trace\":\"" << c.trace << "\",\"cpus\":[" << c.cpus[0];
    for (std::size_t i = 1; i < c.cpus.size(); ++i)
        std::cout << ',' << c.cpus[i];
    std::cout << "],\"readers\":" << readers;
    report_padding(c);
    std::cout << ",\"pad_scope\":\"" << c.pad_scope << "\",\"items\":" << c.items << ",\"warmup\":" << c.warmup
              << ",\"payload_bytes\":" << payload_bytes << ",\"arena_bytes\":" << geometry.arena_bytes
              << ",\"segments\":" << json_number(geometry.segments) << ",\"mcache_depth\":" << json_number(geometry.mcache_depth)
              << ",\"allocated_bytes\":" << json_number(geometry.allocated_bytes)
              << ",\"tango_publisher\":";
    if (geometry.tango_publisher)
        std::cout << '"' << geometry.tango_publisher << '"';
    else
        std::cout << "null";
    std::cout << ",\"ns_per_item\":" << 1e9 / rate << ",\"publications_per_second\":" << rate
              << ",\"deliveries_per_second\":" << rate * readers
              << ",\"published_payload_bytes_per_second\":" << payload_bytes / sample.seconds
              << ",\"validation\":" << c.validate << ",\"valid\":" << sample.valid << "}\n";
    return sample.valid ? 0 : 1;
}

int compare(const Config &c, const Trace &sizes, Geometry geometry, auto &writer, auto &readers)
{
    if (c.calibration_probe)
    {
        if (geometry.mcache_depth)
        {
            const auto depth = *geometry.mcache_depth;
            const auto credit_interval = std::clamp(depth / 8, std::size_t{1}, std::size_t{64});
            if (depth < byte_calibration::probe_backlog(sizes) + credit_interval - 1)
                throw std::invalid_argument("Tango depth cannot hold the calibration backlog and outstanding credits");
        }
        const auto run = [&]<unsigned Padding>() {
            return byte_calibration::probe<Padding>(writer, readers[0], sizes, c.probe_first,
                                                    c.schedule ? &*c.schedule : nullptr, c.copy_class_correction,
                                                    inline_small_kernel<false, std::remove_reference_t<decltype(readers[0])>>(c));
        };
        const auto measured = c.reader_padding == 16 ? run.template operator()<16>() : run.template operator()<0>();
        std::cout << std::boolalpha << "{\"calibration_probe\":true,\"policy\":\"" << c.policy << "\",\"trace\":\""
                  << c.trace << "\",\"probe_first\":" << c.probe_first << ",\"valid\":" << measured.valid
                  << ",\"writer_function_ip\":" << measured.writer_function << ",\"reader_function_ip\":" << measured.reader_function
                  << ",\"marker_ip\":" << measured.marker_function
                  << ",\"segments\":" << json_number(geometry.segments) << ",\"mcache_depth\":" << json_number(geometry.mcache_depth)
                  << ",\"tango_publisher\":";
        if (geometry.tango_publisher) std::cout << '"' << geometry.tango_publisher << '"'; else std::cout << "null";
        const auto classes =
            geometry.aligned_segment_stride
                ? byte_calibration::inline_copy_classes(sizes, c.probe_first, measured.observed_payload, geometry.arena_bytes,
                                                        *geometry.segments, geometry.aligned_segment_stride)
                : byte_calibration::copy_classes(sizes, c.probe_first, measured.observed_payload,
                                                 geometry.arena_bytes, geometry.segments.value_or(0));
        std::cout << ",\"probe_copy_classes\":[" << classes.front();
        for (std::size_t i = 1; i < classes.size(); ++i) std::cout << ',' << classes[i];
        std::cout << ']';
        report_padding(c);
        std::cout << "}\n";
        return measured.valid ? 0 : 1;
    }
    const auto sample = c.validate ? measure<true>(c, sizes, writer, readers)
                                   : measure<false>(c, sizes, writer, readers);
    return report(c, sizes, geometry, sample);
}

template <class Ring>
int compare_bring(const Config &c, const Trace &sizes)
{
    auto endpoints = Ring::create();
    std::vector<typename Ring::Reader> readers;
    readers.reserve(c.cpus.size() - 1);
    for (std::size_t i = 1; i < c.cpus.size(); ++i)
    {
        auto reader = endpoints.subscriptions.try_subscribe();
        if (!reader)
            throw std::runtime_error("initial reader registration failed on a quiescent ring");
        readers.push_back(std::move(*reader));
    }
    Geometry geometry{Ring::capacity, Ring::capacity / Ring::segment_size, {}, {}};
    if constexpr (requires { Ring::physical_segment_bytes; })
        geometry.aligned_segment_stride = Ring::physical_segment_bytes;
    return compare(c, sizes, geometry, endpoints.writer, readers);
}

template <std::size_t Segments>
int select_bring(const Config &c, const Trace &sizes)
{
    if (c.policy == "adapt128")
        return compare_bring<bring::SizeWeightedSpmcByteRing<capacity, Segments>>(c, sizes);
    if (c.policy == "inline")
        return compare_bring<bring::InlineHeaderSpmcByteRing<capacity, Segments>>(c, sizes);
    throw std::invalid_argument("unknown or disabled --policy: " + std::string(c.policy));
}
} // namespace

int main(int argc, char **argv)
{
    try
    {
        const auto c = parse(argc, argv);
        const auto sizes = byte_workload::frame_sizes(c.trace);
        broadcast_bench::AffinityScope affinity(c.cpus);
#ifdef BRING_HAS_TANGO_BYTE_RING
        if (c.policy == "tango")
        {
            auto ring = byte_bench::TangoByteRing::create(capacity, std::ranges::max(sizes), c.cpus.size() - 1, c.tango_depth);
            return compare(c, sizes, {ring.dcache_bytes, {}, ring.mcache_depth, ring.allocated_bytes, ring.publisher_mode},
                                         ring.writer, ring.readers);
        }
#endif
        return c.segments == 2 ? select_bring<2>(c, sizes) : select_bring<4>(c, sizes);
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << '\n';
        return 2;
    }
}
