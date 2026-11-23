#include "bring/queues/spmc/spmc_broadcast_queue.hpp"
#include "broadcast_adapters.hpp"
#include "broadcast_benchmark.hpp"

using namespace broadcast_bench;

template <std::size_t Capacity, std::size_t Segments> static void measure_spmc(benchmark::State &state, std::size_t readers)
{
    constexpr bring::QueueOptions options{.reclamation_segments = Segments, .publication_block = 8};
    measure<SpmcAdapter<bring::SpmcBroadcastQueue<Payload, Capacity, options>>>(state, readers);
}

static void BM_Spmc_MultiReader(benchmark::State &state)
{
    const auto readers = state.range(0);
    if (state.range(1) == 32768)
        measure_spmc<32768, 2>(state, readers);
    else if (state.range(2) == 2)
        measure_spmc<16384, 2>(state, readers);
    else if (state.range(2) == 4)
        measure_spmc<16384, 4>(state, readers);
    else
        measure_spmc<16384, 8>(state, readers);
}

static void BM_Spmc_WriteOnly(benchmark::State &state)
{
    measure_spmc<16384, 2>(state, 0);
}

BENCHMARK(BM_Spmc_WriteOnly)->UseManualTime();
BENCHMARK(BM_Spmc_MultiReader)
    ->Apply(
        [](benchmark::internal::Benchmark *benchmark)
        {
            for (const int readers : {1, 2, 4, 7, 8})
            {
                for (const int segments : {2, 4, 8})
                    benchmark->Args({readers, 16384, segments});
                benchmark->Args({readers, 32768, 2});
            }
        })
    ->ArgNames({"readers", "capacity", "segments"})
    ->UseManualTime();
BENCHMARK_MAIN();
