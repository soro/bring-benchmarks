#include "bring/queues/spsc/banked_spsc_queue.hpp"

#include <algorithm>
#include <barrier>
#include <cerrno>
#include <charconv>
#include <chrono>
#include <cstdint>
#include <iostream>
#include <limits>
#include <stdexcept>
#include <string_view>
#include <system_error>
#include <thread>

#if defined(__linux__)
#include <pthread.h>
#endif

namespace
{
struct Payload
{
    std::uint64_t words[8];
};
struct Config
{
    std::size_t items = 1000000;
    std::size_t batch = 1;
    int writer_cpu = -1;
    int reader_cpu = -1;
    bool threaded = false;
};

std::size_t number(std::string_view text)
{
    std::size_t result = 0;
    const auto [end, error] = std::from_chars(text.data(), text.data() + text.size(), result);
    if (error != std::errc{} || end != text.data() + text.size())
        throw std::invalid_argument("invalid nonnegative integer");
    return result;
}

Config parse(int argc, char **argv)
{
    Config c;
    for (int i = 1; i < argc; ++i)
    {
        const std::string_view option = argv[i];
        if (option == "--threaded")
            c.threaded = true;
        else
        {
            if (++i == argc)
                throw std::invalid_argument("option requires a value");
            const std::string_view value = argv[i];
            if (option == "--items")
                c.items = number(value);
            else if (option == "--batch")
                c.batch = number(value);
            else if (option == "--writer-cpu" || option == "--reader-cpu")
            {
                const auto cpu = number(value);
                if (cpu > static_cast<std::size_t>(std::numeric_limits<int>::max()))
                    throw std::invalid_argument("CPU index is too large");
                (option == "--writer-cpu" ? c.writer_cpu : c.reader_cpu) = static_cast<int>(cpu);
            }
            else
                throw std::invalid_argument("unknown option");
        }
    }
    if (c.items == 0 || c.batch == 0)
        throw std::invalid_argument("use positive items/batch");
    if (!c.threaded && c.reader_cpu != -1)
        throw std::invalid_argument("--reader-cpu requires --threaded");
    if (c.threaded && (c.writer_cpu == -1) != (c.reader_cpu == -1))
        throw std::invalid_argument("explicit threaded placement requires both --writer-cpu and --reader-cpu");
    if (c.threaded && c.writer_cpu >= 0 && c.writer_cpu == c.reader_cpu)
        throw std::invalid_argument("writer and reader require distinct logical CPUs");
    return c;
}

struct Placement
{
    int error = 0;
#if defined(__linux__)
    cpu_set_t mask{};
#endif
};

Placement place(int cpu) noexcept
{
    Placement placement;
#if defined(__linux__)
    const auto self = pthread_self();
    placement.error = pthread_getaffinity_np(self, sizeof(placement.mask), &placement.mask);
    if (placement.error || cpu < 0)
        return placement;
    if (cpu >= CPU_SETSIZE || !CPU_ISSET(cpu, &placement.mask))
    {
        placement.error = EINVAL;
        return placement;
    }
    cpu_set_t requested{};
    CPU_SET(cpu, &requested);
    placement.error = pthread_setaffinity_np(self, sizeof(requested), &requested);
    if (!placement.error)
    {
        placement.error = pthread_getaffinity_np(self, sizeof(placement.mask), &placement.mask);
        if (!placement.error && !CPU_EQUAL(&requested, &placement.mask))
            placement.error = EINVAL;
    }
#else
    if (cpu >= 0)
        placement.error = static_cast<int>(std::errc::operation_not_supported);
#endif
    return placement;
}

std::ostream &operator<<(std::ostream &out, const Placement &placement)
{
#if defined(__linux__)
    bool first = true;
    for (int cpu = 0; cpu < CPU_SETSIZE; ++cpu)
        if (CPU_ISSET(cpu, &placement.mask))
        {
            out << (first ? "" : ",") << cpu;
            first = false;
        }
    return out;
#else
    (void)placement;
    return out << "unknown";
#endif
}

Payload payload(std::uint64_t sequence)
{
    Payload result;
    for (std::size_t i = 0; i < 8; ++i)
        result.words[i] = sequence + i;
    return result;
}

int run(const Config &config)
{
    using Q = bring::BankedSpscQueue<Payload, 16384, bring::QueueOptions{.publication_block = 4}>;
    auto [writer, reader] = Q::create();
    std::size_t produced = 0;
    std::size_t consumed = 0;
    std::uint64_t checksum = 0;
    bool valid = true;
    auto inspect = [&](const Payload &value) noexcept
    {
        for (std::size_t i = 0; i < 8; ++i)
        {
            valid &= value.words[i] == consumed + i;
            checksum += value.words[i];
        }
        ++consumed;
    };
    auto produce = [&]
    {
        if (config.batch == 1)
        {
            if (writer.try_write(payload(produced)))
                ++produced;
        }
        else
            (void)writer.produce_batch(std::min(config.batch, config.items - produced),
                                       [&](auto values) noexcept
                                       {
                                           for (auto &value : values)
                                               value = payload(produced++);
                                       });
    };
    auto consume = [&]
    {
        if (config.batch == 1)
            (void)reader.try_consume(inspect);
        else
            (void)reader.consume_batch(config.batch,
                                       [&](auto values) noexcept
                                       {
                                           for (const auto &value : values)
                                               inspect(value);
                                       });
    };

    Placement writer_placement, reader_placement;
    std::chrono::steady_clock::time_point start;
    if (config.threaded)
    {
        std::barrier ready(2, [&]() noexcept { start = std::chrono::steady_clock::now(); });
        std::thread consumer(
            [&]
            {
                reader_placement = place(config.reader_cpu);
                ready.arrive_and_wait();
                if (writer_placement.error || reader_placement.error)
                    return;
                while (consumed != config.items)
                    consume();
            });
        // Both threads inherit the caller's mask before either narrows its own.
        writer_placement = place(config.writer_cpu);
        ready.arrive_and_wait();
        if (!writer_placement.error && !reader_placement.error)
            while (produced != config.items)
                produce();
        consumer.join();
        if (reader_placement.error)
            throw std::system_error(reader_placement.error, std::generic_category(), "reader affinity");
        if (writer_placement.error)
            throw std::system_error(writer_placement.error, std::generic_category(), "writer affinity");
    }
    else
    {
        writer_placement = place(config.writer_cpu);
        if (writer_placement.error)
            throw std::system_error(writer_placement.error, std::generic_category(), "writer affinity");
        reader_placement = writer_placement;
        start = std::chrono::steady_clock::now();
        // Deterministic same-thread work for instruction profiling. No retries,
        // pacing, or inter-core transfers are included in this mode.
        while (produced != config.items)
        {
            produce();
            while (consumed != produced)
                consume();
        }
    }
    const auto elapsed = std::chrono::steady_clock::now() - start;
    std::cout << "threaded=" << config.threaded << " affinity=" << (config.writer_cpu < 0 ? "inherited" : "explicit")
              << " writer_mask=" << writer_placement << " reader_mask=" << reader_placement
              << " items=" << consumed << " batch=" << config.batch << " metadata_bytes=" << Q::publication_metadata_bytes
              << " ns/item=" << std::chrono::duration<double, std::nano>(elapsed).count() / static_cast<double>(config.items) << " checksum=" << checksum << " valid=" << valid << '\n';
    return valid && produced == consumed ? 0 : 1;
}
} // namespace

int main(int argc, char **argv)
{
    try
    {
        return run(parse(argc, argv));
    }
    catch (const std::exception &e)
    {
        std::cerr << e.what() << "\nUsage: spsc_probe [--items N] [--batch N]"
                  << " [--threaded] [--writer-cpu N] [--reader-cpu N]\n";
        return 1;
    }
}
