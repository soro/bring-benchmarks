#pragma once

#include "broadcast_harness.hpp"

#include <benchmark/benchmark.h>
#include <cstdlib>

namespace broadcast_bench
{
#ifdef BRING_BROADCAST_VALIDATE
inline constexpr bool validate = true;
#else
inline constexpr bool validate = false;
#endif

inline std::uint64_t environment_number(const char *name, std::uint64_t fallback)
{
    const char *text = std::getenv(name);
    if (!text)
        return fallback;
    const std::string_view value(text);
    std::uint64_t result = 0;
    const auto [end, error] = std::from_chars(value.data(), value.data() + value.size(), result);
    if (error != std::errc{} || end != value.data() + value.size() || result == 0 || result > 1000000000)
        throw std::invalid_argument(std::string(name) + " must be in 1..1000000000");
    return result;
}

inline Config configuration(std::size_t readers)
{
    const char *cpus = std::getenv("BRING_BENCH_CPUS");
    if (!cpus)
        throw std::invalid_argument("set BRING_BENCH_CPUS to writer,reader,... logical CPU IDs; placement is never guessed");
    Config config;
    config.cpus = parse_cpus(cpus);
    if (config.cpus.size() < readers + 1)
        throw std::invalid_argument("BRING_BENCH_CPUS has too few CPUs for this reader count");
    config.cpus.resize(readers + 1);
    config.messages = environment_number("BRING_BENCH_MESSAGES", config.messages);
    config.timeout = std::chrono::milliseconds(environment_number("BRING_BENCH_TIMEOUT_MS", config.timeout.count()));
    return config;
}

inline void reader_arguments(benchmark::internal::Benchmark *benchmark)
{
    for (const int readers : {1, 2, 4, 7, 8})
        benchmark->Arg(readers);
    benchmark->ArgName("readers")->UseManualTime();
}

template <typename Adapter> void measure(benchmark::State &state, std::size_t readers)
{
    try
    {
        const auto config = configuration(readers);
        std::string label = validate ? "validation;cpus=" : "checksum;cpus=";
        for (std::size_t i = 0; i < config.cpus.size(); ++i)
            label += (i ? "," : "") + std::to_string(config.cpus[i]);
        label += ";messages/round=" + std::to_string(config.messages);
        state.SetLabel(label);
        std::uint64_t written = 0, delivered = 0, writer_retries = 0, reader_retries = 0;
        for (auto _ : state)
        {
            const auto sample = run<validate>([](std::size_t count) { return Adapter(count); }, config);
            state.SetIterationTime(sample.seconds);
            written += sample.written;
            for (const auto &reader : sample.readers)
            {
                delivered += reader.count;
                reader_retries += reader.retries;
            }
            writer_retries += sample.writer_retries;
        }
        state.SetItemsProcessed(static_cast<std::int64_t>(written));
        state.SetBytesProcessed(static_cast<std::int64_t>(written * sizeof(Payload)));
        state.counters["deliveries/s"] = benchmark::Counter(static_cast<double>(delivered), benchmark::Counter::kIsRate);
        state.counters["readers"] = static_cast<double>(readers);
        state.counters["ReadPerWrite"] = written ? static_cast<double>(delivered) / written : 0;
        if constexpr (validate)
        {
            state.counters["writer_retries/write"] = written ? static_cast<double>(writer_retries) / written : 0;
            state.counters["reader_retries/delivery"] = delivered ? static_cast<double>(reader_retries) / delivered : 0;
        }
    }
    catch (const std::exception &error)
    {
        state.SkipWithError(error.what());
    }
    catch (...)
    {
        state.SkipWithError("queue adapter threw a non-standard exception");
    }
}
} // namespace broadcast_bench
