#include "benchmark_common.hpp"
#include "bring/optimized_broadcast_buffer.hpp"

// Define the buffer type
using BenchBuffer =
    BroadcastRingBuffer<16384 * 128,
                        4>; // Size similar to other benches (16k * 128 bytes)

static void BM_OptimizedBuffer_WriteOnly(benchmark::State &state) {
  pin_thread(0);
  auto buffer = std::make_unique<BenchBuffer>();
  TestData test_data;
  test_data.sequence_number = 0;

  for (auto _ : state) {
    auto write_guard = buffer->allocate(sizeof(TestData));
    if (write_guard) {
      memcpy(write_guard->data(), &test_data, sizeof(TestData));
      test_data.sequence_number++;
    } else {
      // Reset if full
      buffer = std::make_unique<BenchBuffer>();
    }
  }
  state.SetBytesProcessed(state.iterations() * sizeof(TestData));
}

static void BM_OptimizedBuffer_MultiReader(benchmark::State &state) {
  pin_thread(0); // Pin writer to core 0
  const int num_readers = static_cast<int>(state.range(0));
  auto buffer = std::make_unique<BenchBuffer>();

  std::vector<std::atomic<size_t>> received_counts(num_readers);
  for (auto &count : received_counts) {
    count.store(0, std::memory_order_relaxed);
  }

  std::atomic<bool> start_benchmark(false);
  std::atomic<bool> stop_readers(false);

  // Barrier to sync start
  std::barrier sync_point(num_readers + 1);

  std::vector<std::thread> readers;
  for (int reader_id = 0; reader_id < num_readers; ++reader_id) {
    readers.emplace_back([&buffer, reader_id, &received_counts,
                          &start_benchmark, &stop_readers, &sync_point]() {
      int core;
      if (reader_id < 7) {
        core = (reader_id + 1) * 2;
      } else {
        core = 3 + (reader_id - 7) * 2;
      }
      pin_thread(core);

      auto subscriber = buffer->subscribe();

      sync_point.arrive_and_wait(); // Ready

      while (!start_benchmark.load(std::memory_order_acquire)) {
        benchmark_reader_wait();
      }

      while (!stop_readers.load(std::memory_order_acquire)) {
        auto res = subscriber.poll();
        if (res) {
          received_counts[reader_id].fetch_add(1, std::memory_order_relaxed);
        } else {
          benchmark_reader_wait();
        }
      }
    });
  }

  sync_point.arrive_and_wait();
  start_benchmark.store(true, std::memory_order_release);

  TestData test_data;
  test_data.sequence_number = 0;

  for (auto _ : state) {
    while (true) {
      auto write_guard = buffer->allocate(sizeof(TestData));
      if (write_guard) {
        memcpy(write_guard->data(), &test_data, sizeof(TestData));
        test_data.sequence_number++;
        break;
      } else {
        benchmark_writer_wait();
      }
    }
  }

  stop_readers.store(true, std::memory_order_release);
  for (auto &reader : readers) {
    reader.join();
  }

  size_t total_read = 0;
  for (const auto &count : received_counts) {
    total_read += count.load(std::memory_order_relaxed);
  }

  state.SetBytesProcessed(state.iterations() * sizeof(TestData));
  state.counters["TotalRead"] =
      benchmark::Counter(static_cast<double>(total_read));
  state.counters["ReadPerWriter"] =
      benchmark::Counter(static_cast<double>(total_read) / state.iterations());
}

BENCHMARK(BM_OptimizedBuffer_WriteOnly)->MinTime(5.0);
BENCHMARK(BM_OptimizedBuffer_MultiReader)
    ->Range(1, 8)
    ->UseRealTime()
    ->MinTime(5.0);

BENCHMARK_MAIN();
