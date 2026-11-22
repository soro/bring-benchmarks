#include "benchmark_common.hpp"

#if BRING_BENCHMARKS_HAS_BBQ
#include <bbq.h>
#endif

#include <folly/ProducerConsumerQueue.h>

#include <atomic>
#include <barrier>
#include <cstddef>
#include <memory>
#include <thread>

namespace {

constexpr size_t kQueueSize = 16384;
constexpr size_t kDefaultBlockSize = 64;
constexpr size_t kSmallBlockSize = 8;

using FollyQueue = folly::ProducerConsumerQueue<TestData>;
#if BRING_BENCHMARKS_HAS_BBQ
using BBQQueueBlock64 =
    PEX::BBQ::SPSC::Queue<TestData, kQueueSize, kQueueSize / kDefaultBlockSize>;
using BBQQueueBlock8 =
    PEX::BBQ::SPSC::Queue<TestData, kQueueSize, kQueueSize / kSmallBlockSize>;
#endif

void BM_FollyProducerConsumerQueue_Spsc(benchmark::State &state) {
  pin_thread(0);

  auto queue = std::make_unique<FollyQueue>(kQueueSize);
  std::atomic<bool> start_benchmark(false);
  std::atomic<bool> stop_consumer(false);
  size_t received_count = 0;
  std::barrier sync_point(2);

  std::thread consumer([&]() {
    pin_thread(2);
    TestData value{};
    size_t local_received_count = 0;

    sync_point.arrive_and_wait();

    while (!start_benchmark.load(std::memory_order_acquire)) {
      benchmark_reader_wait();
    }

    while (!stop_consumer.load(std::memory_order_acquire)) {
      if (queue->read(value)) {
        benchmark::DoNotOptimize(value);
        ++local_received_count;
      } else {
        benchmark_reader_wait();
      }
    }

    received_count = local_received_count;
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
  state.counters["ReadPerWrite"] =
      benchmark::Counter(static_cast<double>(received_count) /
                         static_cast<double>(state.iterations()));
}

void BM_FollyProducerConsumerQueue_Spsc_FrontPtr(benchmark::State &state) {
  pin_thread(0);

  auto queue = std::make_unique<FollyQueue>(kQueueSize);
  std::atomic<bool> start_benchmark(false);
  std::atomic<bool> stop_consumer(false);
  size_t received_count = 0;
  std::barrier sync_point(2);

  std::thread consumer([&]() {
    pin_thread(2);
    size_t local_received_count = 0;

    sync_point.arrive_and_wait();

    while (!start_benchmark.load(std::memory_order_acquire)) {
      benchmark_reader_wait();
    }

    while (!stop_consumer.load(std::memory_order_acquire)) {
      if (auto *value = queue->frontPtr()) {
        benchmark::DoNotOptimize(*value);
        queue->popFront();
        ++local_received_count;
      } else {
        benchmark_reader_wait();
      }
    }

    received_count = local_received_count;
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
  state.counters["ReadPerWrite"] =
      benchmark::Counter(static_cast<double>(received_count) /
                         static_cast<double>(state.iterations()));
}

#if BRING_BENCHMARKS_HAS_BBQ
template <typename QueueType> void BM_BBQ_Spsc_Impl(benchmark::State &state) {
  pin_thread(0);

  auto queue = std::make_unique<QueueType>();
  std::atomic<bool> start_benchmark(false);
  std::atomic<bool> stop_consumer(false);
  size_t received_count = 0;
  std::barrier sync_point(2);

  std::thread consumer([&]() {
    pin_thread(2);
    TestData value{};
    size_t local_received_count = 0;

    sync_point.arrive_and_wait();

    while (!start_benchmark.load(std::memory_order_acquire)) {
      benchmark_reader_wait();
    }

    while (!stop_consumer.load(std::memory_order_acquire)) {
      if (queue->dequeue(value)) {
        benchmark::DoNotOptimize(value);
        ++local_received_count;
      } else {
        benchmark_reader_wait();
      }
    }

    received_count = local_received_count;
  });

  sync_point.arrive_and_wait();
  start_benchmark.store(true, std::memory_order_release);

  TestData test_data{};
  for (auto _ : state) {
    while (!queue->enqueue(test_data)) {
      benchmark_writer_wait();
    }
    benchmark::DoNotOptimize(test_data);
    ++test_data.sequence_number;
  }

  stop_consumer.store(true, std::memory_order_release);
  consumer.join();

  state.SetBytesProcessed(state.iterations() * sizeof(TestData));
  state.SetItemsProcessed(state.iterations());
  state.counters["ReadPerWrite"] =
      benchmark::Counter(static_cast<double>(received_count) /
                         static_cast<double>(state.iterations()));
}

void BM_BBQ_Spsc(benchmark::State &state) {
  BM_BBQ_Spsc_Impl<BBQQueueBlock64>(state);
}

void BM_BBQ_Spsc_Block8(benchmark::State &state) {
  BM_BBQ_Spsc_Impl<BBQQueueBlock8>(state);
}
#endif

} // namespace

BENCHMARK(BM_FollyProducerConsumerQueue_Spsc)->UseRealTime()->MinTime(5.0);
BENCHMARK(BM_FollyProducerConsumerQueue_Spsc_FrontPtr)
    ->UseRealTime()
    ->MinTime(5.0);
#if BRING_BENCHMARKS_HAS_BBQ
BENCHMARK(BM_BBQ_Spsc)->UseRealTime()->MinTime(5.0);
BENCHMARK(BM_BBQ_Spsc_Block8)->UseRealTime()->MinTime(5.0);
#endif

BENCHMARK_MAIN();
