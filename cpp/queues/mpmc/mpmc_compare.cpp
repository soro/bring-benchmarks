// Fixed-work 2P/2C comparison. Use an external process timeout when testing
// progress; the measured loops deliberately contain only caller-controlled retries.
#include "bring/queues/mpmc/masked_mpmc_queue.hpp"
#include "bring/queues/mpmc/rotating_masked_mpmc_queue.hpp"
#include "../../comparisons/broadcast_harness.hpp"
#include "../../reader_padding.hpp"

#if defined(BRING_HAS_BLOCK_BOUNDED_QUEUE)
#include "../../comparisons/block_bounded_endpoints.hpp"
#endif
#if defined(BRING_HAS_DISRUPTOR_WORKER_POOL)
#include "../../comparisons/disruptor_worker_pool.hpp"
#endif

#include <algorithm>
#include <array>
#include <atomic>
#include <barrier>
#include <bit>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <thread>
#include <vector>

namespace
{
using broadcast_bench::Clock;
using broadcast_bench::Payload;
constexpr std::size_t capacity = 16384;
constexpr std::size_t block = 32;
constexpr std::string_view disruptor_name = "disruptor-worker-pool";
#ifdef BRING_BBQ_UNREPAIRED_INVALID
// INVALID concurrency benchmark: upstream may recycle a slot while a reader still accesses it.
// A passing workload checksum cannot establish correctness.
constexpr std::string_view bbq_name = "block-bounded-queue-unrepaired-invalid";
#else
constexpr std::string_view bbq_name = "block-bounded-queue";
#endif
#ifdef BRING_MPMC_DIAGNOSTICS
constexpr bool diagnose = true;
#else
constexpr bool diagnose = false;
#endif

struct Config
{
    std::string implementation;
    std::uint64_t items = 5000000;
    std::uint64_t warmup = 65536;
    std::size_t padding = 0;
    std::vector<int> cpus;
};

std::uint64_t number(std::string_view value)
{
    std::uint64_t n = 0;
    const auto [end, error] = std::from_chars(value.data(), value.data() + value.size(), n);
    if (error != std::errc{} || end != value.data() + value.size() || n > 1000000000)
        throw std::invalid_argument("expected an integer in 0..1000000000");
    return n;
}

Config parse(int argc, char **argv)
{
    Config c;
    for (int i = 1; i < argc; ++i)
    {
        const std::string_view key = argv[i];
        if (++i == argc)
            throw std::invalid_argument("missing option value");
        const std::string_view value = argv[i];
        if (key == "--implementation")
            c.implementation = value;
        else if (key == "--cpus")
            c.cpus = broadcast_bench::parse_cpus(value);
        else if (key == "--items")
            c.items = number(value);
        else if (key == "--warmup")
            c.warmup = number(value);
        else if (key == "--reader-padding")
            c.padding = number(value);
        else
            throw std::invalid_argument("unknown option: " + std::string(key));
    }
    if (c.implementation != "masked" && c.implementation != "rotating-masked" && c.implementation != "rotating-masked-short-epoch" && c.implementation != bbq_name &&
        c.implementation != disruptor_name)
        throw std::invalid_argument("unknown MPMC implementation: " + c.implementation);
    if (!c.items || c.items % 2 || c.warmup % 2)
        throw std::invalid_argument("items and warmup must be even, and items must be positive");
    if (c.padding != 0 && c.padding != 16)
        throw std::invalid_argument("--reader-padding must be 0 or 16");
    if (c.padding && !reader_padding_supported)
        throw std::invalid_argument("reader instruction padding is unavailable for this toolchain");
    if (c.cpus.size() != 4)
        throw std::invalid_argument("--cpus requires writer0,writer1,reader0,reader1");
    std::vector<std::string> cores;
    for (int cpu : c.cpus)
    {
        std::ifstream topology("/sys/devices/system/cpu/cpu" + std::to_string(cpu) + "/topology/thread_siblings_list");
        std::string core;
        if (!(topology >> core) || std::find(cores.begin(), cores.end(), core) != cores.end())
            throw std::invalid_argument("four distinct physical cores with readable Linux topology are required");
        cores.push_back(core);
    }
    return c;
}

using Masked = bring::MaskedMpmcQueue<Payload, capacity, 2, 2, block>;
using Rotating = bring::RotatingMaskedMpmcQueue<Payload, capacity, 2, 2, block>;
using ShortEpoch = bring::RotatingMaskedMpmcQueue<Payload, capacity, 2, 2, block, 2>;

// CLI limits put even the longest warmup plus timed phase below ticket exhaustion.
static_assert(Masked::ticket_limit >= 2000000000);

template <typename Queue> struct MaskedAdapter
{
    using Implementation = Queue;
    decltype(Queue::create()) endpoints = Queue::create();

    bool write(unsigned id, const Payload &value)
    {
        return endpoints.writers[id].try_write(value) == Queue::Result::success;
    }
    bool read(unsigned id, Payload &value)
    {
        return endpoints.readers[id].try_read(value) == Queue::Result::success;
    }
};

#if defined(BRING_HAS_BLOCK_BOUNDED_QUEUE)
struct BbqAdapter
{
    BlockBoundedEndpoints<Payload> endpoints{capacity, block};
    bool write(unsigned, const Payload &value)
    {
        return endpoints.writer.try_write(value);
    }
    bool read(unsigned, Payload &value)
    {
        return endpoints.reader.try_consume([&](const Payload &item) noexcept { value = item; });
    }
};
#endif

struct alignas(64) ConsumerResult
{
    std::vector<std::uint64_t> seen;
    bool valid = true;
    std::uint64_t checksum = 0;
    std::uint64_t retries = 0;

    void check(const Payload &value, std::uint64_t first, std::uint64_t count) noexcept
    {
        const auto seq = value.sequence_number;
        if (seq < first || seq >= first + count)
        {
            valid = false;
            return;
        }
        auto &word = seen[seq / 64];
        const auto bit = std::uint64_t{1} << (seq % 64);
        valid &= (word & bit) == 0;
        word |= bit;
        for (std::size_t i = 0; i < 7; ++i)
            valid &= value.payload[i] == seq + i + 1;
    }
};

template <typename Queue> std::uint64_t produce(Queue &q, unsigned id, std::uint64_t first, std::uint64_t count)
{
    std::uint64_t retries = 0;
    // Each producer gets a disjoint half of this phase's sequence numbers.
    first += id * (count / 2);
    for (std::uint64_t i = 0; i < count / 2; ++i)
    {
        const auto value = broadcast_bench::make_payload(first + i);
        while (!q.write(id, value))
            if constexpr (diagnose)
                ++retries;
    }
    return retries;
}

template <std::size_t Padding> struct ReadWork
{
    ConsumerResult *result;
    std::uint64_t first, count;
    std::uint64_t sum = 0;

    void operator()(const Payload &value) noexcept
    {
        sum += value.sequence_number;
        if constexpr (diagnose)
            result->check(value, first, count);
        reader_padding<Padding>();
    }
};

template <std::size_t Padding, typename Queue> void consume(Queue &q, unsigned id, std::uint64_t first, std::uint64_t count, ConsumerResult &result)
{
    ReadWork<Padding> work{&result, first, count};
    std::uint64_t retries = 0;
    if constexpr (requires { q.consume_phase(id, first, count, work); })
        q.consume_phase(id, first, count, work);
    else
    {
        for (std::uint64_t i = 0; i < count / 2; ++i)
        {
            Payload value;
            while (!q.read(id, value))
                if constexpr (diagnose)
                    ++retries;
            work(value);
        }
    }
    result.checksum = work.sum;
    result.retries = retries;
}

template <typename Queue, std::size_t Padding> int run(const Config &c)
{
    broadcast_bench::AffinityScope affinity(c.cpus);
    Queue q;
    std::array<ConsumerResult, 2> consumers;
    if constexpr (diagnose)
        for (auto &r : consumers)
            r.seen.resize((c.warmup + c.items + 63) / 64);

    std::array<std::uint64_t, 2> warm_sums{}, writer_retries{};
    std::array<Clock::time_point, 4> finished;
    Clock::time_point start;
    std::barrier warm_done(4, [&]() noexcept { start = Clock::now(); });
    enum class Launch
    {
        waiting,
        run,
        cancel
    };
    std::atomic<Launch> launch{Launch::waiting};
    std::vector<std::jthread> threads;
    try
    {
        for (unsigned id = 0; id < 4; ++id)
        {
            // A new Linux thread inherits its creator's affinity. Pin before
            // launch so setup failures can be reported before peers start.
            broadcast_bench::pin(c.cpus[id]);
            threads.emplace_back(
                [&, id]
                {
                    launch.wait(Launch::waiting, std::memory_order_acquire);
                    if (launch.load(std::memory_order_relaxed) == Launch::cancel)
                        return;
                    if (id < 2)
                    {
                        produce(q, id, 0, c.warmup);
                        warm_done.arrive_and_wait();
                        writer_retries[id] = produce(q, id, c.warmup, c.items);
                    }
                    else
                    {
                        auto &result = consumers[id - 2];
                        consume<Padding>(q, id - 2, 0, c.warmup, result);
                        warm_sums[id - 2] = result.checksum;
                        warm_done.arrive_and_wait();
                        consume<Padding>(q, id - 2, c.warmup, c.items, result);
                    }
                    finished[id] = Clock::now();
                });
        }
    }
    catch (...)
    {
        launch.store(Launch::cancel, std::memory_order_release);
        launch.notify_all();
        throw;
    }
    launch.store(Launch::run, std::memory_order_release);
    launch.notify_all();
    for (auto &thread : threads)
        thread.join();

    const auto checksum = consumers[0].checksum + consumers[1].checksum;
    const auto n = c.items;
    bool valid = warm_sums[0] + warm_sums[1] == c.warmup * (c.warmup - 1) / 2 && checksum == n * c.warmup + n * (n - 1) / 2;
    if constexpr (diagnose)
    {
        valid &= consumers[0].valid && consumers[1].valid;
        std::uint64_t distinct = 0;
        for (std::size_t i = 0; i < consumers[0].seen.size(); ++i)
        {
            const auto a = consumers[0].seen[i], b = consumers[1].seen[i];
            valid &= (a & b) == 0;
            distinct += std::popcount(a | b);
        }
        valid &= distinct == c.warmup + n;
    }
    const auto elapsed = std::chrono::duration<double, std::nano>(*std::max_element(finished.begin(), finished.end()) - start).count();
    std::cout << std::setprecision(12) << "{\"implementation\":\"" << c.implementation << "\",\"diagnostics\":" << (diagnose ? "true" : "false")
              << ",\"producers\":2,\"consumers\":2,\"capacity\":" << capacity << ",\"block\":";
    if (c.implementation == disruptor_name)
        std::cout << "null";
    else
        std::cout << block;
    std::cout << ",\"payload\":" << sizeof(Payload) << ",\"items\":" << n << ",\"warmup\":" << c.warmup << ",\"reader_padding\":" << Padding << ",\"cpus\":[" << c.cpus[0] << ',' << c.cpus[1] << ','
              << c.cpus[2] << ',' << c.cpus[3] << "],\"ns_per_item\":" << elapsed / n << ",\"checksum\":" << checksum;
    if constexpr (requires { Queue::Implementation::epoch_ticket_limit; })
        std::cout << ",\"epoch_tickets\":" << Queue::Implementation::epoch_ticket_limit;
    if constexpr (diagnose)
    {
        if (c.implementation == disruptor_name)
            std::cout << ",\"writer_retries\":null,\"reader_retries\":null";
        else
            std::cout << ",\"writer_retries\":" << writer_retries[0] + writer_retries[1] << ",\"reader_retries\":" << consumers[0].retries + consumers[1].retries;
    }
#ifdef BRING_BBQ_UNREPAIRED_INVALID
    if (c.implementation == bbq_name)
    {
        std::cout << ",\"valid\":false,\"workload_checks_passed\":" << (valid ? "true" : "false") << "}\n";
        return valid ? 0 : 1;
    }
#endif
    std::cout << ",\"valid\":" << (valid ? "true" : "false") << "}\n";
    return valid ? 0 : 1;
}
} // namespace

int main(int argc, char **argv)
{
    try
    {
        const Config c = parse(argc, argv);
        if (c.implementation == "masked")
            return c.padding ? run<MaskedAdapter<Masked>, 16>(c) : run<MaskedAdapter<Masked>, 0>(c);
        if (c.implementation == "rotating-masked")
            return c.padding ? run<MaskedAdapter<Rotating>, 16>(c) : run<MaskedAdapter<Rotating>, 0>(c);
        if (c.implementation == "rotating-masked-short-epoch")
            return c.padding ? run<MaskedAdapter<ShortEpoch>, 16>(c) : run<MaskedAdapter<ShortEpoch>, 0>(c);
        if (c.implementation == disruptor_name)
        {
#if defined(BRING_HAS_DISRUPTOR_WORKER_POOL)
            return c.padding ? run<DisruptorWorkerPool<Payload, capacity, ReadWork<16>>, 16>(c) : run<DisruptorWorkerPool<Payload, capacity, ReadWork<0>>, 0>(c);
#else
            throw std::invalid_argument("configure with BRING_WORKER_POOL_DISRUPTOR_SOURCE_DIR to compare the Disruptor worker pool");
#endif
        }
#if defined(BRING_HAS_BLOCK_BOUNDED_QUEUE)
        return c.padding ? run<BbqAdapter, 16>(c) : run<BbqAdapter, 0>(c);
#else
        throw std::invalid_argument("configure with BRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR to compare block-bounded-queue");
#endif
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << '\n';
        return 2;
    }
}
