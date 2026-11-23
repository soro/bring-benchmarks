#pragma once

#include "../reader_padding.hpp"

#include <algorithm>
#include <atomic>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <exception>
#include <latch>
#include <optional>
#include <stdexcept>
#include <string>
#include <string_view>
#include <system_error>
#include <thread>
#include <vector>

#if defined(__linux__)
#include <pthread.h>
#endif

namespace broadcast_bench
{
using Clock = std::chrono::steady_clock;

struct Payload
{
    std::uint64_t sequence_number;
    std::uint64_t payload[7];
};
static_assert(sizeof(Payload) == 64);

inline Payload make_payload(std::uint64_t sequence) noexcept
{
    return {sequence, {sequence + 1, sequence + 2, sequence + 3, sequence + 4, sequence + 5, sequence + 6, sequence + 7}};
}

inline std::uint64_t expected_checksum(std::uint64_t messages) noexcept
{
    // Sum all eight words of sequences [0, messages), modulo 2^64.
    return 4 * messages * (messages - 1) + 28 * messages;
}

inline std::vector<int> parse_cpus(std::string_view text)
{
    std::vector<int> cpus;
    while (!text.empty())
    {
        const auto comma = text.find(',');
        const auto token = text.substr(0, comma);
        int cpu = -1;
        const auto [end, error] = std::from_chars(token.data(), token.data() + token.size(), cpu);
        if (error != std::errc{} || end != token.data() + token.size() || cpu < 0 || std::find(cpus.begin(), cpus.end(), cpu) != cpus.end())
            throw std::invalid_argument("CPU list must contain distinct nonnegative integers");
        cpus.push_back(cpu);
        if (comma == std::string_view::npos)
            return cpus;
        text.remove_prefix(comma + 1);
    }
    throw std::invalid_argument("CPU list is empty or ends with a comma");
}

inline void pin(int cpu)
{
#if defined(__linux__)
    if (cpu < 0 || cpu >= CPU_SETSIZE)
        throw std::invalid_argument("CPU exceeds the supported affinity mask");
    cpu_set_t set;
    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    if (const int error = pthread_setaffinity_np(pthread_self(), sizeof(set), &set))
        throw std::system_error(error, std::generic_category(), "setting CPU affinity");
#else
    (void)cpu;
    throw std::runtime_error("explicit CPU affinity is currently supported on Linux only");
#endif
}

// Also restores the calling thread's mask between Google Benchmark cases.
class AffinityScope
{
#if defined(__linux__)
    cpu_set_t saved_{};
#endif
  public:
    explicit AffinityScope(const std::vector<int> &cpus)
    {
        if (cpus.empty())
            throw std::invalid_argument("a writer CPU is required");
#if defined(__linux__)
        if (const int error = pthread_getaffinity_np(pthread_self(), sizeof(saved_), &saved_))
            throw std::system_error(error, std::generic_category(), "reading CPU affinity");
        for (std::size_t i = 0; i < cpus.size(); ++i)
        {
            const int cpu = cpus[i];
            if (cpu < 0 || cpu >= CPU_SETSIZE || !CPU_ISSET(cpu, &saved_))
                throw std::invalid_argument("requested CPU is outside the calling thread's allowed mask");
            if (std::find(cpus.begin(), cpus.begin() + i, cpu) != cpus.begin() + i)
                throw std::invalid_argument("writer and readers require distinct logical CPUs");
        }
#endif
        pin(cpus.front());
    }
    AffinityScope(const AffinityScope &) = delete;
    AffinityScope &operator=(const AffinityScope &) = delete;
    ~AffinityScope()
    {
#if defined(__linux__)
        // Failure must not silently contaminate subsequent cases' placement.
        if (pthread_setaffinity_np(pthread_self(), sizeof(saved_), &saved_))
            std::terminate();
#endif
    }
};

enum class ReaderWork { checksum, sequence };

inline std::uint64_t expected_reader_sum(ReaderWork work, std::uint64_t messages) noexcept
{
    return work == ReaderWork::checksum ? expected_checksum(messages) : messages * (messages - 1) / 2;
}

// An engaged zero executes the same padding dispatch as a positive count.
using ReaderPadding = std::optional<unsigned>;

struct Config
{
    std::uint64_t messages = 1 << 20;
    std::vector<int> cpus; // Writer first; one subsequent CPU per reader.
    std::chrono::milliseconds timeout{30000};
    ReaderWork reader_work = ReaderWork::checksum;
    std::vector<ReaderPadding> padding{}; // Empty selects the ordinary unpadded loop for every reader.
};

struct alignas(64) ReaderResult
{
    std::uint64_t count = 0;
    std::uint64_t checksum = 0;
    std::uint64_t retries = 0; // Populated only by the validation instantiation.
    bool valid = true;
    Clock::time_point finished{};
    std::exception_ptr failure;
};

struct Sample
{
    double seconds = 0;
    std::uint64_t written = 0;
    std::uint64_t writer_retries = 0;
    std::vector<ReaderResult> readers;
};

// Only unsuccessful queue calls touch this watchdog. Successful iterations do
// not poll any shared cancellation/stop flag. No pause/yield policy is imposed.
// Internal control flow: cancellation must not replace the original failure.
struct Cancelled
{
};

class RetryWatchdog
{
    std::atomic<bool> &cancelled_;
    Clock::time_point deadline_;
    unsigned attempts_ = 0;

  public:
    RetryWatchdog(std::atomic<bool> &cancelled, Clock::time_point deadline) : cancelled_(cancelled), deadline_(deadline) {}
    bool retried() const noexcept { return attempts_ != 0; }

    void failed()
    {
        if (++attempts_ % 1024 != 0)
            return;
        if (cancelled_.load(std::memory_order_relaxed))
            throw Cancelled{};
        if (Clock::now() >= deadline_)
            throw std::runtime_error("broadcast timed out before every reader drained");
    }
};

// Keep the measured loops independent of thread startup and error reporting.
template <bool Validate, ReaderWork Work, bool Padded, typename Reader>
[[gnu::noinline]] ReaderResult consume(Reader &reader, std::uint64_t messages, RetryWatchdog &watchdog, unsigned nops)
{
    ReaderResult result;
    for (std::uint64_t sequence = 0; sequence < messages; ++sequence)
    {
        while (!reader.try_consume(
            [&](const Payload &value) noexcept
            {
                result.checksum += value.sequence_number;
                if constexpr (Work == ReaderWork::checksum)
                    for (const auto word : value.payload)
                        result.checksum += word;
                if constexpr (Validate)
                {
                    result.valid &= value.sequence_number == sequence;
                    for (std::size_t word = 0; word < 7; ++word)
                        result.valid &= value.payload[word] == sequence + word + 1;
                }
            }))
        {
            if constexpr (Validate)
                ++result.retries;
            watchdog.failed();
        }
        if constexpr (Padded)
            runtime_reader_padding::pad(nops);
    }
    result.finished = Clock::now();
    result.count = messages;
    return result;
}

template <bool Validate, typename Reader> auto reader_loop(ReaderWork work, ReaderPadding padding)
{
    if (work == ReaderWork::sequence)
        return padding ? &consume<Validate, ReaderWork::sequence, true, Reader> : &consume<Validate, ReaderWork::sequence, false, Reader>;
    return padding ? &consume<Validate, ReaderWork::checksum, true, Reader> : &consume<Validate, ReaderWork::checksum, false, Reader>;
}

template <bool Validate, typename Writer> [[gnu::noinline]] std::uint64_t produce(Writer &writer, std::uint64_t messages, RetryWatchdog &watchdog)
{
    std::uint64_t retries = 0;
    for (std::uint64_t sequence = 0; sequence < messages; ++sequence)
    {
        const auto value = make_payload(sequence);
        while (!writer.try_write(value))
        {
            if constexpr (Validate)
                ++retries;
            watchdog.failed();
        }
    }
    return retries;
}

struct alignas(64) Cancellation
{
    std::atomic<bool> requested{false};
};

// Adapter contract: subscribe(id) before publication; try_write(payload) and
// reader.try_consume(callback) are nonblocking. Consume invokes callback exactly
// once on success while the payload is protected. An adapter must not hide an
// unbounded wait inside either try operation: the watchdog cannot interrupt it.
template <bool Validate, typename Factory> Sample run(Factory make_queue, const Config &config)
{
    if (config.messages == 0 || config.messages > 1000000000 || config.timeout.count() <= 0)
        throw std::invalid_argument("messages must be in 1..1000000000 and timeout must be positive");
    AffinityScope affinity(config.cpus);
    const auto reader_count = config.cpus.size() - 1;
    if (!config.padding.empty() && config.padding.size() != reader_count)
        throw std::invalid_argument("padding needs one setting per reader");
    for (const auto nops : config.padding)
        if (nops && (!runtime_reader_padding::supported || *nops > runtime_reader_padding::max_nops))
            throw std::invalid_argument("unsupported reader padding");
    auto queue = make_queue(reader_count);
    using Reader = decltype(queue.subscribe(std::size_t{}));
    // Some adapters have small, mutable cursors. Isolate those as well as results.
    struct alignas(64) Endpoint
    {
        Reader reader;
    };
    std::vector<Endpoint> endpoints;
    endpoints.reserve(reader_count);
    for (std::size_t i = 0; i < reader_count; ++i)
        endpoints.push_back({queue.subscribe(i)});

    Sample sample;
    sample.readers.resize(reader_count);
    std::latch ready(reader_count);
    std::latch start(1);
    Cancellation cancellation;
    auto &cancelled = cancellation.requested;
    Clock::time_point deadline;
    std::vector<std::jthread> threads;
    threads.reserve(reader_count);

    auto read = [&](std::size_t id)
    {
        auto &result = sample.readers[id];
        try
        {
            pin(config.cpus[id + 1]);
        }
        catch (...)
        {
            result.failure = std::current_exception();
            cancelled.store(true, std::memory_order_relaxed);
        }
        ready.count_down();
        start.wait();
        if (cancelled.load(std::memory_order_relaxed))
            return;
        try
        {
            RetryWatchdog watchdog(cancelled, deadline);
            const auto padding = config.padding.empty() ? ReaderPadding{} : config.padding[id];
            const auto loop = reader_loop<Validate, Reader>(config.reader_work, padding);
            result = loop(endpoints[id].reader, config.messages, watchdog, padding.value_or(0));
        }
        catch (const Cancelled &)
        {
            // The failing endpoint retains the cause; report it after joining.
        }
        catch (...)
        {
            result.failure = std::current_exception();
            cancelled.store(true, std::memory_order_relaxed);
        }
    };
    try
    {
        for (std::size_t i = 0; i < reader_count; ++i)
            threads.emplace_back(read, i);
    }
    catch (...)
    {
        // Release already-created threads before jthread joins them on unwind.
        cancelled.store(true, std::memory_order_relaxed);
        start.count_down();
        throw;
    }

    ready.wait();
    const auto began = Clock::now();
    deadline = began + config.timeout;
    const bool setup_failed = cancelled.load(std::memory_order_relaxed);
    start.count_down();
    std::exception_ptr writer_failure;
    if (!setup_failed)
    {
        try
        {
            RetryWatchdog watchdog(cancelled, deadline);
            sample.writer_retries = produce<Validate>(queue, config.messages, watchdog);
            sample.written = config.messages;
        }
        catch (const Cancelled &)
        {
        }
        catch (...)
        {
            writer_failure = std::current_exception();
            cancelled.store(true, std::memory_order_relaxed);
        }
    }
    auto finished = Clock::now();
    for (auto &thread : threads)
        thread.join();

    // Inspect failures before counts: cancelled peers deliberately did not drain.
    if (writer_failure)
        std::rethrow_exception(writer_failure);
    for (const auto &reader : sample.readers)
        if (reader.failure)
            std::rethrow_exception(reader.failure);
    for (std::size_t id = 0; id < reader_count; ++id)
    {
        const auto &reader = sample.readers[id];
        if (reader.count != config.messages || !reader.valid || reader.checksum != expected_reader_sum(config.reader_work, config.messages))
            throw std::runtime_error("reader " + std::to_string(id) + ": payload/order/count validation failed");
        finished = std::max(finished, reader.finished);
    }
    sample.seconds = std::chrono::duration<double>(finished - began).count();
    return sample;
}
} // namespace broadcast_bench
