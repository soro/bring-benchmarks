#include "benchmark_common.hpp"
#include "bring/optimized_broadcast_queue_2.hpp"

#include <folly/ProducerConsumerQueue.h>

#include <atomic>
#include <barrier>
#include <cstddef>
#include <memory>
#include <thread>

namespace {

constexpr size_t kQueueSize = 16384;

using BringQueue = BroadcastQueue<TestData, kQueueSize, 4>;
using FollyQueue = folly::ProducerConsumerQueue<TestData>;

void BM_BringOptimized2_Spsc(benchmark::State &state) {
  pin_thread(0);

  auto queue = std::make_unique<BringQueue>();
  std::atomic<bool> start_benchmark(false);
  std::atomic<bool> stop_consumer(false);
  std::atomic<size_t> received_count(0);
  std::barrier sync_point(2);

  std::thread consumer([&]() {
    pin_thread(2);
    auto subscriber = queue->subscribe();

    sync_point.arrive_and_wait();

    while (!start_benchmark.load(std::memory_order_acquire)) {
      benchmark_reader_wait();
    }

    while (!stop_consumer.load(std::memory_order_acquire)) {
      if (auto *value = subscriber.poll()) {
        benchmark::DoNotOptimize(*value);
        received_count.fetch_add(1, std::memory_order_relaxed);
      } else {
        benchmark_reader_wait();
      }
    }
  });

  sync_point.arrive_and_wait();
  start_benchmark.store(true, std::memory_order_release);

  TestData test_data{};
  for (auto _ : state) {
    while (true) {
      auto guard = queue->allocate();
      if (guard) {
        guard->emplace(test_data);
        benchmark::DoNotOptimize(test_data);
        ++test_data.sequence_number;
        break;
      }
      benchmark_writer_wait();
    }
  }

  stop_consumer.store(true, std::memory_order_release);
  consumer.join();

  state.SetBytesProcessed(state.iterations() * sizeof(TestData));
  state.SetItemsProcessed(state.iterations());
  state.counters["ReadPerWrite"] = benchmark::Counter(
      static_cast<double>(received_count.load(std::memory_order_relaxed)) /
      static_cast<double>(state.iterations()));
}

void BM_FollyProducerConsumerQueue_Spsc(benchmark::State &state) {
  pin_thread(0);

  auto queue = std::make_unique<FollyQueue>(kQueueSize);
  std::atomic<bool> start_benchmark(false);
  std::atomic<bool> stop_consumer(false);
  std::atomic<size_t> received_count(0);
  std::barrier sync_point(2);

  std::thread consumer([&]() {
    pin_thread(2);
    TestData value{};

    sync_point.arrive_and_wait();

    while (!start_benchmark.load(std::memory_order_acquire)) {
      benchmark_reader_wait();
    }

    while (!stop_consumer.load(std::memory_order_acquire)) {
      if (queue->read(value)) {
        benchmark::DoNotOptimize(value);
        received_count.fetch_add(1, std::memory_order_relaxed);
      } else {
        benchmark_reader_wait();
      }
    }
  });

  sync_point.arrive_and_wait();
  start_benchmark.store(true, std::memory_order_release);

  TestData test_data{};
  for (auto _ : state) {
    while (!queue->write(test_data)) {
      benchmark_writer_wait();
    }
    benchmark::DoNotOptimize(test_data);
    ++test_data.sequence_number;
  }

  stop_consumer.store(true, std::memory_order_release);
  consumer.join();

  state.SetBytesProcessed(state.iterations() * sizeof(TestData));
  state.SetItemsProcessed(state.iterations());
  state.counters["ReadPerWrite"] = benchmark::Counter(
      static_cast<double>(received_count.load(std::memory_order_relaxed)) /
      static_cast<double>(state.iterations()));
}

} // namespace

BENCHMARK(BM_BringOptimized2_Spsc)->UseRealTime()->MinTime(5.0);
BENCHMARK(BM_FollyProducerConsumerQueue_Spsc)->UseRealTime()->MinTime(5.0);

BENCHMARK_MAIN();
