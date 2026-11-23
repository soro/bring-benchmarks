#include "bring/queues/spsc/banked_spsc_queue.hpp"
#include "bring/queues/spsc/two_tier_spsc_queue.hpp"
#include "../spmc/spmc_broadcast_queue.hpp"
#include "../../reader_padding.hpp"

#ifdef BRING_HAS_BLOCK_BOUNDED_QUEUE
#include "../../comparisons/block_bounded_endpoints.hpp"
#endif

#include <array>
#include <barrier>
#include <bit>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <iomanip>
#include <iostream>
#include <stdexcept>
#include <string>
#include <string_view>
#include <thread>

#if defined(__linux__)
#include <pthread.h>
#endif

namespace
{
using Clock = std::chrono::steady_clock;
#ifdef BRING_SPSC_DIAGNOSTICS
constexpr bool diagnostics = true;
#else
constexpr bool diagnostics = false;
#endif

struct Config
{
    std::string implementation = "dual";
    std::string mode = "threaded";
    std::size_t items = 5000000;
    std::size_t warmup = 65536;
    std::size_t capacity = 16384;
    std::size_t block = 4;
    std::size_t payload = 64;
    std::size_t batch = 1;
    std::size_t writer_work = 0;
    std::size_t reader_work = 0;
    std::size_t reader_padding = 0;
    std::size_t burst = 1;
    int writer_cpu = -1;
    int reader_cpu = -1;
};

std::size_t number(std::string_view text)
{
    std::size_t value = 0;
    const auto [end, error] = std::from_chars(text.data(), text.data() + text.size(), value);
    if (error != std::errc{} || end != text.data() + text.size() || value > 1000000000)
        throw std::invalid_argument("expected integer in 0..1000000000");
    return value;
}

Config parse(int argc, char **argv)
{
    Config c;
    for (int i = 1; i < argc; ++i)
    {
        const std::string_view option = argv[i];
        if (++i == argc)
            throw std::invalid_argument("option requires a value");
        const std::string_view value = argv[i];
        if (option == "--implementation")
            c.implementation = value;
        else if (option == "--mode")
            c.mode = value;
        else if (option == "--items")
            c.items = number(value);
        else if (option == "--warmup")
            c.warmup = number(value);
        else if (option == "--capacity")
            c.capacity = number(value);
        else if (option == "--block")
            c.block = number(value);
        else if (option == "--payload")
            c.payload = number(value);
        else if (option == "--batch")
            c.batch = number(value);
        else if (option == "--writer-work")
            c.writer_work = number(value);
        else if (option == "--reader-work")
            c.reader_work = number(value);
        else if (option == "--reader-padding")
            c.reader_padding = number(value);
        else if (option == "--burst")
            c.burst = number(value);
        else if (option == "--writer-cpu")
            c.writer_cpu = static_cast<int>(number(value));
        else if (option == "--reader-cpu")
            c.reader_cpu = static_cast<int>(number(value));
        else
            throw std::invalid_argument("unknown option: " + std::string(option));
    }
    if (c.implementation != "single" && c.implementation != "banked" && c.implementation != "dual" &&
        c.implementation != "spmc-one-reader" && c.implementation != "block-bounded-queue")
        throw std::invalid_argument("unknown implementation");
#ifndef BRING_HAS_BLOCK_BOUNDED_QUEUE
    if (c.implementation == "block-bounded-queue")
        throw std::invalid_argument("configure BRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR to build the external comparison");
#endif
    if (c.reader_padding != 0 && (c.reader_padding != 16 || !reader_padding_supported))
        throw std::invalid_argument("supported reader padding is 0 or 16 NOPs on x86 and AArch64 with GNU-style assembly");
    if (c.batch != 1 && (c.reader_padding || c.implementation == "spmc-one-reader" || c.implementation == "block-bounded-queue"))
        throw std::invalid_argument("reader padding and the external comparison require scalar transfers (--batch 1)");
    if (c.mode != "serial" && c.mode != "threaded")
        throw std::invalid_argument("mode must be serial or threaded");
    if (!c.items || !c.burst || c.burst > c.capacity / 2)
        throw std::invalid_argument("items and burst must be positive; burst <= capacity/2");
    if (c.capacity != 1024 && c.capacity != 16384)
        throw std::invalid_argument("capacity must be 1024 or 16384");
    if (c.block != 4 && c.block != 8 && c.block != 16 && c.block != 64)
        throw std::invalid_argument("block must be 4, 8, 16, or 64");
    if (c.payload != 8 && c.payload != 64 && c.payload != 256)
        throw std::invalid_argument("payload must be 8, 64, or 256 bytes");
    if (c.batch != 1 && c.batch != 64)
        throw std::invalid_argument("batch must be 1 or 64");
    if (c.writer_cpu < 0 || (c.mode == "threaded" && (c.reader_cpu < 0 || c.reader_cpu == c.writer_cpu)))
        throw std::invalid_argument("explicit writer CPU and distinct reader CPU required for threaded mode");
    if (c.mode == "serial" && (c.writer_work || c.reader_work))
        throw std::invalid_argument("serial mode is for queue instruction profiling; use zero work");
    if (c.implementation == "single" && c.block != 4)
        throw std::invalid_argument("single uses block=4 as a canonical label (one bank has no block-dependent store address)");
    return c;
}

int pin(int cpu)
{
#if defined(__linux__)
    if (cpu < 0 || cpu >= CPU_SETSIZE)
        return EINVAL;
    cpu_set_t set;
    CPU_ZERO(&set);
    CPU_SET(cpu, &set);
    return pthread_setaffinity_np(pthread_self(), sizeof(set), &set);
#else
    (void)cpu;
    return 1;
#endif
}

template <std::size_t Words> struct Payload
{
    std::uint64_t words[Words];
};

template <std::size_t Words> Payload<Words> payload(std::uint64_t sequence) noexcept
{
    Payload<Words> value;
    for (std::size_t i = 0; i < Words; ++i)
        value.words[i] = sequence + i;
    return value;
}

// A carried dependency prevents independent iterations from running in parallel.
// Its final value is reported; there are no per-iteration compiler barriers.
std::uint64_t work(std::uint64_t state, std::size_t iterations) noexcept
{
    for (std::size_t i = 0; i < iterations; ++i)
        state = std::rotl(state * 0x9e3779b97f4a7c15ULL, 17) + 0xd1b54a32d192ed03ULL;
    return state;
}

struct alignas(64) Result
{
    std::uint64_t checksum = 0;
    std::uint64_t work_state = 1;
    std::uint64_t retries = 0;
    bool valid = true;
    Clock::time_point finished{};
};

// Dispatch API and zero-work specialization before starting either timed loop.
// Diagnostic validation/retry counters are compiled into a separate executable.
template <typename Writer, std::size_t Words, std::size_t Batch, bool Work> Result produce(Writer &writer, std::size_t first, std::size_t count, std::size_t iterations, std::size_t burst)
{
    std::uint64_t checksum = 0, work_state = 1, retries = 0;
    bool valid = true;
    const auto end = first + count;
    auto next = first;
    while (next != end)
    {
        const auto group_end = Work ? std::min(end, next + burst) : end;
        while (next != group_end)
        {
            if constexpr (Batch == 1)
            {
                const auto value = payload<Words>(next);
                while (!writer.try_write(value))
                    if constexpr (diagnostics)
                        ++retries;
                ++next;
            }
            else
            {
                const auto n = writer.produce_batch(std::min(Batch, group_end - next),
                                                    [&](auto values) noexcept
                                                    {
                                                        for (auto &value : values)
                                                            value = payload<Words>(next++);
                                                    });
                if constexpr (diagnostics)
                    retries += n == 0;
                else
                    (void)n;
            }
        }
        if constexpr (Work)
            work_state = work(work_state ^ next, iterations);
    }
    return {.checksum = checksum, .work_state = work_state, .retries = retries, .valid = valid};
}

template <typename Reader, std::size_t Words, std::size_t Batch, bool Work, unsigned Padding = 0> Result consume(Reader &reader, std::size_t first, std::size_t count, std::size_t iterations, std::size_t burst)
{
    std::uint64_t checksum = 0, work_state = 1, retries = 0;
    bool valid = true;
    const auto end = first + count;
    auto next = first;
    auto inspect = [&](const Payload<Words> &value) noexcept
    {
        checksum += value.words[0];
        if constexpr (diagnostics)
            for (std::size_t i = 0; i < Words; ++i)
                valid &= value.words[i] == next + i;
        ++next;
    };
    while (next != end)
    {
        const auto group_end = Work ? std::min(end, next + burst) : end;
        while (next != group_end)
        {
            if constexpr (Batch == 1)
            {
                while (!reader.try_consume(inspect))
                    if constexpr (diagnostics)
                        ++retries;
                reader_padding<Padding>();
            }
            else
            {
                const auto n = reader.consume_batch(std::min(Batch, group_end - next),
                                                    [&](auto values) noexcept
                                                    {
                                                        for (const auto &value : values)
                                                            inspect(value);
                                                    });
                if constexpr (diagnostics)
                    retries += n == 0;
                else
                    (void)n;
            }
        }
        if constexpr (Work)
            work_state = work(work_state ^ next, iterations);
    }
    if constexpr (requires { reader.release(); })
        reader.release();
    return {.checksum = checksum, .work_state = work_state, .retries = retries, .valid = valid};
}

std::uint64_t expected(std::uint64_t first, std::uint64_t count)
{
    return first * count + count * (count - 1) / 2;
}

// Subscribe before warmup so the broadcast reader receives exactly the same stream.
template <typename Q> auto make_endpoints(const Config &c)
{
    if constexpr (requires { Q::create().subscriptions; })
    {
        auto endpoints = Q::create();
        auto reader = endpoints.subscriptions.try_subscribe();
        if (!reader)
            throw std::runtime_error("initial subscription failed");
        struct Endpoints
        {
            typename Q::Writer writer;
            typename Q::Reader reader;
        };
        return Endpoints{std::move(endpoints.writer), std::move(*reader)};
    }
    else if constexpr (requires { Q::create(); })
        return Q::create();
    else
        return Q(c.capacity, c.block);
}

template <typename Q, std::size_t Words, bool ScalarOnly = false> int run(const Config &c)
{
    const auto error = pin(c.writer_cpu);
    if (error)
        throw std::runtime_error("writer affinity failed: " + std::to_string(error));
    auto endpoints = make_endpoints<Q>(c);
    using Writer = typename Q::Writer;
    using Reader = typename Q::Reader;
    auto write = c.writer_work ? produce<Writer, Words, 1, true> : produce<Writer, Words, 1, false>;
    auto read = c.reader_work ? consume<Reader, Words, 1, true> : consume<Reader, Words, 1, false>;
    if (c.reader_padding == 16)
        read = c.reader_work ? consume<Reader, Words, 1, true, 16> : consume<Reader, Words, 1, false, 16>;
    if constexpr (!ScalarOnly)
    {
        if (c.batch == 64)
        {
            write = c.writer_work ? produce<Writer, Words, 64, true> : produce<Writer, Words, 64, false>;
            read = c.reader_work ? consume<Reader, Words, 64, true> : consume<Reader, Words, 64, false>;
        }
    }
    Result written, received;
    bool warmup_valid = true;
    Clock::time_point start;
    if (c.mode == "threaded")
    {
        int reader_error = 0;
        // The first barrier starts warmup; the second resets the timer. No
        // shared timing, stop, progress, or occupancy variables in transfer loops.
        std::barrier phase(2, [&]() noexcept { start = Clock::now(); });
        std::thread thread(
            [&]
            {
                reader_error = pin(c.reader_cpu);
                phase.arrive_and_wait();
                if (reader_error)
                    return;
                const auto warm = read(endpoints.reader, 0, c.warmup, c.reader_work, c.burst);
                warmup_valid = warm.valid && warm.checksum == expected(0, c.warmup);
                phase.arrive_and_wait();
                received = read(endpoints.reader, c.warmup, c.items, c.reader_work, c.burst);
                received.finished = Clock::now();
            });
        phase.arrive_and_wait();
        if (!reader_error)
        {
            (void)write(endpoints.writer, 0, c.warmup, c.writer_work, c.burst);
            phase.arrive_and_wait();
            written = write(endpoints.writer, c.warmup, c.items, c.writer_work, c.burst);
            written.finished = Clock::now();
        }
        thread.join();
        if (reader_error)
            throw std::runtime_error("reader affinity failed: " + std::to_string(reader_error));
    }
    else
    {
        auto transfer = [&](std::size_t first, std::size_t count)
        {
            Result result;
            for (auto next = first; next != first + count;)
            {
                const auto n = std::min(c.burst, first + count - next);
                (void)write(endpoints.writer, next, n, 0, 1);
                const auto part = read(endpoints.reader, next, n, 0, 1);
                result.checksum += part.checksum;
                result.valid &= part.valid;
                result.retries += part.retries;
                next += n;
            }
            return result;
        };
        const auto warm = transfer(0, c.warmup);
        warmup_valid = warm.valid && warm.checksum == expected(0, c.warmup);
        start = Clock::now();
        received = transfer(c.warmup, c.items);
        written.finished = received.finished = Clock::now();
    }
    const auto elapsed = std::chrono::duration<double, std::nano>(std::max(written.finished, received.finished) - start).count();
    const bool valid = warmup_valid && received.valid && received.checksum == expected(c.warmup, c.items);
    std::cout << std::setprecision(12) << "{\"implementation\":\"" << c.implementation << "\",\"mode\":\"" << c.mode << "\",\"diagnostics\":" << (diagnostics ? "true" : "false")
              << ",\"items\":" << c.items << ",\"warmup\":" << c.warmup << ",\"capacity\":" << c.capacity << ",\"block\":" << c.block << ",\"payload\":" << c.payload << ",\"batch\":" << c.batch
              << ",\"writer_work\":" << c.writer_work << ",\"reader_work\":" << c.reader_work << ",\"reader_padding\":" << c.reader_padding << ",\"burst\":" << c.burst << ",\"writer_cpu\":" << c.writer_cpu << ",\"reader_cpu\":" << c.reader_cpu
              << ",\"metadata_bytes\":";
    if constexpr (requires { Q::publication_metadata_bytes; })
        std::cout << Q::publication_metadata_bytes;
    else
        std::cout << "null";
    if (c.implementation == "block-bounded-queue")
        std::cout << ",\"upstream_revision\":\"38a90ca258df3e924d803f284b4c0d6e944a201d\",\"upstream_patch\":\"read-before-release,acquire-allocation\"";
    std::cout << ",\"ns_per_item\":" << elapsed / c.items << ",\"checksum\":" << received.checksum
              << ",\"writer_work_state\":" << written.work_state << ",\"reader_work_state\":" << received.work_state << ",\"writer_retries\":";
    if constexpr (diagnostics)
        std::cout << written.retries;
    else
        std::cout << "null";
    std::cout << ",\"reader_retries\":";
    if constexpr (diagnostics)
        std::cout << received.retries;
    else
        std::cout << "null";
    std::cout << ",\"valid\":" << (valid ? "true" : "false") << "}\n";
    return valid ? 0 : 1;
}

template <std::size_t Words, std::size_t Capacity, std::size_t Block> int publication(const Config &c)
{
    constexpr bring::QueueOptions options{.reclamation_segments = 4, .publication_block = Block};
    if (c.implementation == "dual")
        return run<bring::TwoTierSpscQueue<Payload<Words>, Capacity, options>, Words>(c);
    if (c.implementation == "spmc-one-reader")
        return run<broadcast_bench::SpmcBroadcastQueue<Payload<Words>, Capacity, options>, Words, true>(c);
    using Banked = bring::BankedSpscQueue<Payload<Words>, Capacity, options>;
    static_assert(Banked::publication_metadata_bytes == 8 * Banked::cache_line_size);
    return run<Banked, Words>(c);
}

template <std::size_t Words, std::size_t Capacity> int geometry(const Config &c)
{
    if (c.implementation == "single")
    {
        constexpr bring::QueueOptions options{.reclamation_segments = 4, .publication_block = 4};
        return run<bring::detail::BasicSpscQueue<Payload<Words>, Capacity, options, 1>, Words>(c);
    }
    switch (c.block)
    {
    case 4:
        return publication<Words, Capacity, 4>(c);
    case 8:
        return publication<Words, Capacity, 8>(c);
    case 16:
        return publication<Words, Capacity, 16>(c);
    default:
        return publication<Words, Capacity, 64>(c);
    }
}

template <std::size_t Words> int capacity(const Config &c)
{
#ifdef BRING_HAS_BLOCK_BOUNDED_QUEUE
    if (c.implementation == "block-bounded-queue")
        return run<BlockBoundedEndpoints<Payload<Words>>, Words, true>(c);
#endif
    return c.capacity == 1024 ? geometry<Words, 1024>(c) : geometry<Words, 16384>(c);
}
} // namespace

int main(int argc, char **argv)
{
    try
    {
        const auto c = parse(argc, argv);
        if (c.payload == 8)
            return capacity<1>(c);
        if (c.payload == 64)
            return capacity<8>(c);
        return capacity<32>(c);
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << "\nOptions: --implementation single|banked|dual|spmc-one-reader|block-bounded-queue --mode serial|threaded"
                  << " --items N --warmup N --capacity 1024|16384 --block 4|8|16|64"
                  << " --payload 8|64|256 --batch 1|64 --writer-work N --reader-work N --reader-padding 0|16"
                  << " --burst N --writer-cpu N --reader-cpu N\n";
        return 1;
    }
}
