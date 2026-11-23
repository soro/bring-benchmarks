#pragma once

#include "broadcast_calibration.hpp"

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
    if (const char *work = std::getenv("BRING_BENCH_READER_WORK"))
    {
        if (std::string_view(work) == "minimal")
            config.reader_work = ReaderWork::sequence;
        else if (std::string_view(work) != "checksum")
            throw std::invalid_argument("BRING_BENCH_READER_WORK must be minimal or checksum");
    }
    config.messages = environment_number("BRING_BENCH_MESSAGES", config.messages);
    config.timeout = std::chrono::milliseconds(environment_number("BRING_BENCH_TIMEOUT_MS", config.timeout.count()));
    return config;
}

template <typename Adapter> std::optional<Calibration> configure_padding(Config &config)
{
    const auto readers = config.cpus.size() - 1;
    const char *setting = std::getenv("BRING_BENCH_READER_PADDING");
    const std::string_view padding = setting ? setting : "0";
    std::optional<Calibration> calibration;
    if (padding == "writer+1")
    {
        if constexpr (validate)
            throw std::invalid_argument("writer+1 applies to the timed executable; use numeric padding for validation");
        if (readers)
        {
            calibration = calibrate<Adapter>(config);
            config.padding = calibration->padding;
        }
    }
    else
    {
        unsigned nops = 0;
        const auto [end, error] = std::from_chars(padding.data(), padding.data() + padding.size(), nops);
        if (error != std::errc{} || end != padding.data() + padding.size() || nops > runtime_reader_padding::max_nops)
            throw std::invalid_argument("BRING_BENCH_READER_PADDING must be writer+1 or an integer in 0..1024");
        if (nops)
            config.padding.assign(readers, nops);
    }
    return calibration;
}

inline void report_padding(benchmark::State &state, const Config &config, const std::optional<Calibration> &calibration)
{
    const auto readers = config.cpus.size() - 1;
    for (std::size_t i = 0; i < readers; ++i)
    {
        const auto prefix = "reader_" + std::to_string(i) + "_";
        const auto nops = config.padding.empty() ? ReaderPadding{} : config.padding[i];
        state.counters[prefix + "nops"] = nops.value_or(0);
        state.counters[prefix + "padding_dispatch"] = nops.has_value();
        if (calibration)
        {
            double mean = 0, worst_error = 0;
            for (const auto &window : calibration->verification)
            {
                mean += window.readers[i];
                worst_error = std::max(worst_error, std::abs(window.readers[i] - window.writer - 1));
            }
            state.counters[prefix + "instructions/delivery"] = mean / calibration->verification.size();
            state.counters[prefix + "max_match_error"] = worst_error;
        }
    }
    if (calibration)
    {
        state.counters["cal_ring_slots"] = calibration->ring_slots;
        state.counters["cal_warmup_writes"] = calibration_warmup_laps * calibration->ring_slots;
        state.counters["cal_writes/window"] = calibration_window_laps * calibration->ring_slots;
        state.counters["cal_verification_windows"] = calibration->verification.size();
        double mean = 0;
        for (const auto &window : calibration->verification)
            mean += window.writer;
        state.counters["cal_writer_instructions/write"] = mean / calibration->verification.size();
    }
}

template <typename Adapter> void measure(benchmark::State &state, std::size_t readers)
{
    try
    {
        auto config = configuration(readers);
        const auto calibration = configure_padding<Adapter>(config);
        std::string label = config.reader_work == ReaderWork::sequence ? "work=minimal" : "work=checksum";
        label += validate ? ";validation=full" : ";validation=sum";
        label += !readers ? ";padding=n/a" : calibration ? ";padding=writer+1-success-mean" : ";padding=fixed";
        label += ";cpus=";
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
        report_padding(state, config, calibration);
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
