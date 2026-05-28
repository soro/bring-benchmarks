#include "benchmark_common.hpp"
#include "bring/optimized_broadcast_queue.hpp"

// Define the queue type
// NumSegments is uint32_t in optimized_broadcast_queue.hpp
using BenchQueue = BroadcastQueue<TestData, 16384, 4>;

static void BM_Optimized_WriteOnly(benchmark::State &state) {
  BM_WriteOnlyThroughput<BenchQueue>(state);
}

static void BM_Optimized_MultiReader(benchmark::State &state) {
  BM_MultiReaderThroughput<BenchQueue>(state);
}

BENCHMARK(BM_Optimized_WriteOnly);
BENCHMARK(BM_Optimized_MultiReader)->Range(1, 8)->UseRealTime();

BENCHMARK_MAIN();
