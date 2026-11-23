#pragma once

#include "broadcast_harness.hpp"

#include <array>
#include <cmath>
#if defined(__linux__)
#include <cerrno>
#include <linux/perf_event.h>
#include <sys/syscall.h>
#include <unistd.h>
#endif

namespace broadcast_bench
{
// Allow for fractional costs of periodic queue maintenance and the two counter
// reads. Keep the tolerance below half an instruction to distinguish adjacent
// integer NOP counts. Every reader must pass in every verification window.
inline constexpr double match_tolerance = 0.25;
inline constexpr std::size_t calibration_warmup_laps = 2;
inline constexpr std::size_t calibration_window_laps = 5;
inline constexpr std::array<std::size_t, 3> verification_burst_limits{2053, 2063, 2081};

struct InstructionWindow
{
    double writer;
    std::vector<double> readers;
};

struct Calibration
{
    std::size_t ring_slots;
    std::vector<ReaderPadding> padding;
    std::vector<InstructionWindow> verification;
};

// Bound the backlog even when a fully drained reader still pins its segment.
// Odd burst lengths stagger fills relative to segment boundaries.
inline void for_calibration_bursts(std::size_t ring_slots, std::size_t laps,
                                   std::size_t burst_limit, const auto &visit)
{
    const auto max_burst = std::min(burst_limit, ring_slots / 4);
    auto remaining = laps * ring_slots;
    while (remaining)
    {
        const auto messages = std::min(remaining, max_burst);
        visit(messages);
        remaining -= messages;
    }
}

inline ReaderPadding select_padding(double bare_deficit, double dispatch_deficit)
{
    if (std::abs(bare_deficit) <= match_tolerance)
        return std::nullopt;
    const long nops = std::lround(dispatch_deficit);
    if (nops < 0 || nops > runtime_reader_padding::max_nops)
        throw std::runtime_error("writer+1 is outside the range of the reader's padding path");
    return static_cast<unsigned>(nops);
}

#if defined(__linux__)
class InstructionCounter
{
    int fd_;

    struct Counts { std::uint64_t instructions, enabled, running; };
    Counts read_counts() const
    {
        Counts result{};
        const auto n = ::read(fd_, &result, sizeof(result));
        if (n < 0)
            throw std::system_error(errno, std::generic_category(), "reading the retired instruction counter");
        if (n != sizeof(result))
            throw std::runtime_error("retired instruction counter unavailable");
        return result;
    }

  public:
    InstructionCounter()
    {
        perf_event_attr event{};
        event.size = sizeof(event);
        event.type = PERF_TYPE_HARDWARE;
        event.config = PERF_COUNT_HW_INSTRUCTIONS;
        event.pinned = event.exclude_kernel = event.exclude_hv = 1;
        event.read_format = PERF_FORMAT_TOTAL_TIME_ENABLED | PERF_FORMAT_TOTAL_TIME_RUNNING;
        fd_ = static_cast<int>(syscall(SYS_perf_event_open, &event, 0, -1, -1, PERF_FLAG_FD_CLOEXEC));
        if (fd_ < 0)
            throw std::system_error(errno, std::generic_category(), "writer+1 requires user-mode retired instruction counters");
    }
    InstructionCounter(const InstructionCounter &) = delete;
    InstructionCounter &operator=(const InstructionCounter &) = delete;
    ~InstructionCounter() { ::close(fd_); }

    std::uint64_t instructions(auto &&loop) const
    {
        const auto before = read_counts();
        loop();
        const auto after = read_counts();
        if (after.running == before.running || after.running - before.running != after.enabled - before.enabled)
            throw std::runtime_error("retired instruction counter stopped or was multiplexed");
        return after.instructions - before.instructions;
    }
};
#endif

// Measure the same noinline loops called by run(), in the running executable.
// Each window spans whole laps on the same live queue. Within a window, publish
// a bounded burst and drain every subscriber before starting the next burst.
template <typename Adapter> Calibration calibrate(const Config &config)
{
#if defined(__linux__)
    if (!runtime_reader_padding::supported)
        throw std::runtime_error("writer+1 needs support for reader padding on this architecture");

    AffinityScope affinity(config.cpus);
    constexpr auto slots = Adapter::ring_slots;
    static_assert(slots >= 4);
    const auto count = config.cpus.size() - 1;
    Adapter queue(count);
    using Reader = decltype(queue.subscribe(std::size_t{}));
    std::vector<Reader> readers;
    readers.reserve(count);
    for (std::size_t i = 0; i < count; ++i)
        readers.push_back(queue.subscribe(i));
    std::atomic<bool> cancelled{false};
    auto window = [&](std::size_t laps, std::size_t burst_limit, const std::vector<ReaderPadding> &padding)
    {
        RetryWatchdog watchdog(cancelled, Clock::now() + config.timeout);
        std::uint64_t writer_instructions = 0;
        std::vector<std::uint64_t> reader_instructions(count);
        for_calibration_bursts(slots, laps, burst_limit, [&](std::size_t messages)
        {
            pin(config.cpus[0]);
            {
                InstructionCounter counter;
                writer_instructions += counter.instructions([&] { produce<false>(queue, messages, watchdog); });
            }
            for (std::size_t i = 0; i < count; ++i)
            {
                pin(config.cpus[i + 1]);
                const auto loop = reader_loop<false, Reader>(config.reader_work, padding[i]);
                ReaderResult read;
                InstructionCounter counter;
                reader_instructions[i] += counter.instructions([&] {
                    read = loop(readers[i], messages, watchdog, padding[i].value_or(0));
                });
                if (read.count != messages || read.checksum != expected_reader_sum(config.reader_work, messages))
                    throw std::runtime_error("payload check failed during writer+1 calibration");
            }
            if (watchdog.retried())
                throw std::runtime_error("unsuccessful queue operation during writer+1 calibration");
        });
        const double publications = static_cast<double>(laps * slots);
        InstructionWindow result{writer_instructions / publications, {}};
        for (auto instructions : reader_instructions)
            result.readers.push_back(instructions / publications);
        return result;
    };

    const std::vector<ReaderPadding> bare(count);
    window(calibration_warmup_laps, 2039, bare);
    const auto ordinary = window(calibration_window_laps, 2039, bare);
    const auto dispatch = window(calibration_window_laps, 2039, std::vector<ReaderPadding>(count, 0u));
    Calibration result{slots, {}, {}};
    for (std::size_t i = 0; i < count; ++i)
        result.padding.push_back(select_padding(ordinary.writer + 1 - ordinary.readers[i],
                                                dispatch.writer + 1 - dispatch.readers[i]));
    // Vary backlog boundaries across held-out windows while covering every slot.
    for (const auto burst_limit : verification_burst_limits)
    {
        auto observed = window(calibration_window_laps, burst_limit, result.padding);
        for (std::size_t i = 0; i < count; ++i)
            if (std::abs(observed.readers[i] - observed.writer - 1) > match_tolerance)
                throw std::runtime_error("writer+1 verification failed for reader " + std::to_string(i) +
                                         " (writer " + std::to_string(observed.writer) +
                                         ", reader " + std::to_string(observed.readers[i]) + ")");
        result.verification.push_back(std::move(observed));
    }
    return result;
#else
    (void)config;
    throw std::runtime_error("writer+1 calibration requires Linux retired instruction counters");
#endif
}
} // namespace broadcast_bench
