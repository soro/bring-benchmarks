// Tail latency when the writer publishes a final frame and then goes idle.
#include "bring/buffers/spmc/inline_header_spmc_byte_ring.hpp"
#include "bring/buffers/spmc/size_weighted_spmc_byte_ring.hpp"
#include "../../comparisons/broadcast_harness.hpp"

#include <algorithm>
#include <atomic>
#include <charconv>
#include <chrono>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <exception>
#include <iostream>
#include <limits>
#include <span>
#include <stdexcept>
#include <string>
#include <string_view>
#include <thread>
#include <utility>
#include <vector>

namespace
{
using broadcast_bench::Clock;
using broadcast_bench::RetryWatchdog;

struct Config
{
    std::string_view policy = "adapt128";
    std::vector<int> cpus;
    unsigned bytes = 508;
    unsigned burst = 1;
    unsigned rounds = 2048;
    unsigned warmup = 128;
    unsigned idle_us = 50;
    unsigned timeout_seconds = 30;
    bool prefault = true;
};

unsigned number(std::string_view value)
{
    unsigned n = 0;
    const auto [end, error] = std::from_chars(value.data(), value.data() + value.size(), n);
    if (error != std::errc{} || end != value.data() + value.size())
        throw std::invalid_argument("invalid unsigned integer: " + std::string(value));
    return n;
}

Config parse(int argc, char **argv)
{
    Config c;
    for (int i = 1; i < argc; i += 2)
    {
        const std::string_view option = argv[i];
        if (i + 1 == argc)
            throw std::invalid_argument("missing value for " + std::string(option));
        const std::string_view value = argv[i + 1];
        if (option == "--policy") c.policy = value;
        else if (option == "--cpus") c.cpus = broadcast_bench::parse_cpus(value);
        else if (option == "--bytes") c.bytes = number(value);
        else if (option == "--burst") c.burst = number(value);
        else if (option == "--rounds") c.rounds = number(value);
        else if (option == "--warmup") c.warmup = number(value);
        else if (option == "--idle-us") c.idle_us = number(value);
        else if (option == "--timeout-seconds") c.timeout_seconds = number(value);
        else if (option == "--prefault")
        {
            if (value != "0" && value != "1")
                throw std::invalid_argument("--prefault must be 0 or 1");
            c.prefault = value == "1";
        }
        else throw std::invalid_argument("unknown option: " + std::string(option));
    }
    const auto rounds = static_cast<std::uint64_t>(c.warmup) + c.rounds;
    if (c.cpus.size() < 2 || !c.rounds || !c.burst || !c.timeout_seconds || c.bytes < sizeof(std::uint32_t) ||
        rounds > std::numeric_limits<std::uint32_t>::max() / c.burst ||
        std::chrono::microseconds(c.idle_us) >= std::chrono::seconds(c.timeout_seconds))
        throw std::invalid_argument("select at least two CPUs, a payload >=4, positive rounds, burst and timeout, "
                                    "at most UINT32_MAX total records, and an idle gap shorter than the timeout");
    return c;
}

struct alignas(64) ReaderSamples
{
    // Written once after this reader finds an empty queue. The reader only polls the
    // queue thereafter. The writer waits for all readers before the next burst.
    std::atomic<unsigned> ready_round{0};
    std::vector<Clock::time_point> observed;
    std::exception_ptr failure;
};

void print_quantiles(std::vector<std::int64_t> &values)
{
    std::ranges::sort(values);
    auto at = [&](std::size_t percent) { return values[(values.size() * percent + 99) / 100 - 1]; };
    std::cout << "{\"p50\":" << at(50) << ",\"p95\":" << at(95) << ",\"p99\":" << at(99) << ",\"max\":" << values.back() << '}';
}

void read_bursts(auto &reader, const Config &c, ReaderSamples &result, RetryWatchdog &watchdog)
{
    std::uint32_t expected = 0;
    for (std::size_t round = 0; round < result.observed.size(); ++round)
    {
        if (reader.try_consume([](auto) noexcept {}))
            throw std::runtime_error("reader found an unexpected record between bursts");
        result.ready_round.store(static_cast<unsigned>(round + 1), std::memory_order_release);
        for (unsigned item = 0; item < c.burst; ++item, ++expected)
        {
            bool valid = false;
            while (!reader.try_consume([&](std::span<const std::byte> bytes) noexcept {
                if (item == c.burst - 1)
                    result.observed[round] = Clock::now();
                if (bytes.size() != c.bytes)
                    return;
                std::uint32_t got;
                std::memcpy(&got, bytes.data(), sizeof(got));
                valid = got == expected;
            }))
                watchdog.failed();
            if (!valid)
                throw std::runtime_error("reader saw the wrong sequence or size");
        }
    }
}

void write_bursts(auto &writer, const Config &c, std::span<Clock::time_point> published,
                  std::span<const ReaderSamples> readers, RetryWatchdog &watchdog, Clock::time_point deadline)
{
    std::uint32_t sequence = 0;
    for (std::size_t round = 0; round < published.size(); ++round)
    {
        if (Clock::now() >= deadline)
            throw std::runtime_error("idle latency run exceeded its time budget");
        for (auto &reader : readers)
            while (reader.ready_round.load(std::memory_order_acquire) != round + 1)
                watchdog.failed();
        for (unsigned item = 0; item < c.burst; ++item, ++sequence)
        {
            while (!writer.try_write(c.bytes, [&](std::span<std::byte> bytes) noexcept {
                std::memcpy(bytes.data(), &sequence, sizeof(sequence));
                std::memset(bytes.data() + sizeof(sequence), static_cast<int>(sequence & 255u), bytes.size() - sizeof(sequence));
                if (item == c.burst - 1)
                    published[round] = Clock::now();
            }))
                watchdog.failed();
        }
        // No queue or handshake access during this interval. The next burst
        // also requires every reader to have seen this final record and an empty ring.
        std::this_thread::sleep_for(std::chrono::microseconds(c.idle_us));
    }
}

void print_report(const Config &c, std::span<const Clock::time_point> published, std::span<const ReaderSamples> readers)
{
    std::vector<std::int64_t> first, last;
    first.reserve(c.rounds);
    last.reserve(c.rounds);
    for (std::size_t round = c.warmup; round < published.size(); ++round)
    {
        auto earliest = Clock::time_point::max();
        auto latest = Clock::time_point::min();
        for (const auto &reader : readers)
        {
            earliest = std::min(earliest, reader.observed[round]);
            latest = std::max(latest, reader.observed[round]);
        }
        if (earliest < published[round])
            throw std::runtime_error("reader timestamp precedes writer fill completion");
        first.push_back(std::chrono::duration_cast<std::chrono::nanoseconds>(earliest - published[round]).count());
        last.push_back(std::chrono::duration_cast<std::chrono::nanoseconds>(latest - published[round]).count());
    }
    std::cout << "{\"policy\":\"" << c.policy << "\",\"bytes\":" << c.bytes << ",\"burst\":" << c.burst
              << ",\"rounds\":" << c.rounds << ",\"warmup\":" << c.warmup << ",\"idle_us\":" << c.idle_us
              << ",\"prefault\":" << std::boolalpha << c.prefault
              << ",\"readers\":" << readers.size() << ",\"cpus\":[" << c.cpus.front();
    for (std::size_t i = 1; i < c.cpus.size(); ++i)
        std::cout << ',' << c.cpus[i];
    std::cout << "],\"first_reader_ns\":";
    print_quantiles(first);
    std::cout << ",\"last_reader_ns\":";
    print_quantiles(last);
    std::cout << "}\n";
}

template <typename Ring> void measure(const Config &c)
{
    if (c.bytes > Ring::max_record_size)
        throw std::invalid_argument("payload exceeds the segment capacity");
    broadcast_bench::AffinityScope affinity(c.cpus);
    auto endpoints = Ring::create();
    if (c.prefault)
    {
        // A short singleton warmup may cover only a fraction of an arena. The
        // inline publisher writes the next sentinel *after* the start timestamp.
        // Fault in all frame storage before timing, including every segment end.
        for (std::size_t i = 0; i < Ring::capacity / Ring::segment_size; ++i)
        {
            if (!endpoints.writer.try_write(Ring::max_record_size, [](std::span<std::byte> bytes) noexcept {
                    std::fill_n(static_cast<volatile std::byte *>(bytes.data()), bytes.size(), std::byte{});
                }))
                throw std::runtime_error("could not prefault an empty ring");
        }
    }
    const auto rounds = static_cast<std::size_t>(c.warmup) + c.rounds;
    std::vector<Clock::time_point> published(rounds);
    std::vector<ReaderSamples> readers(c.cpus.size() - 1);
    for (auto &result : readers)
        result.observed.resize(rounds);
    const auto deadline = Clock::now() + std::chrono::seconds(c.timeout_seconds);
    broadcast_bench::Cancellation cancellation;
    auto &cancelled = cancellation.requested;
    std::vector<std::jthread> threads;
    threads.reserve(readers.size());
    std::exception_ptr writer_failure;
    try
    {
        for (std::size_t id = 0; id < readers.size(); ++id)
        {
            auto subscriber = endpoints.subscriptions.try_subscribe();
            if (!subscriber)
                throw std::runtime_error("reader registration failed during setup");
            threads.emplace_back([&, id, reader = std::move(*subscriber)]() mutable {
                auto &result = readers[id];
                try
                {
                    broadcast_bench::pin(c.cpus[id + 1]);
                    RetryWatchdog watchdog(cancelled, deadline);
                    read_bursts(reader, c, result, watchdog);
                }
                catch (const broadcast_bench::Cancelled &) {}
                catch (...)
                {
                    result.failure = std::current_exception();
                    cancelled.store(true, std::memory_order_relaxed);
                }
            });
        }

        RetryWatchdog watchdog(cancelled, deadline);
        write_bursts(endpoints.writer, c, published, readers, watchdog, deadline);
    }
    catch (const broadcast_bench::Cancelled &) {}
    catch (...)
    {
        writer_failure = std::current_exception();
        cancelled.store(true, std::memory_order_relaxed);
    }
    for (auto &thread : threads)
        thread.join();
    if (writer_failure)
        std::rethrow_exception(writer_failure);
    for (const auto &reader : readers)
        if (reader.failure)
            std::rethrow_exception(reader.failure);

    print_report(c, published, readers);
}
} // namespace

int main(int argc, char **argv)
{
    try
    {
        const auto c = parse(argc, argv);
        constexpr std::size_t capacity = 1 << 20;
        constexpr std::size_t segments = 4;
        if (c.policy == "adapt128")
            measure<bring::SizeWeightedSpmcByteRing<capacity, segments>>(c);
        else if (c.policy == "inline")
            measure<bring::InlineHeaderSpmcByteRing<capacity, segments>>(c);
        else
            throw std::invalid_argument("--policy must be adapt128 or inline");
        return 0;
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << '\n';
        return 1;
    }
}
