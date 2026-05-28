#pragma once

#include <atomic>
#include <barrier>
#include <benchmark/benchmark.h>
#include <cstdint>
#include <cstring>
#include <memory>
#include <thread>
#include <vector>

#if defined(_MSC_VER) && (defined(_M_IX86) || defined(_M_X64))
#include <intrin.h>
#endif

#if defined(__linux__)
#include <pthread.h>
#endif

inline void pin_thread(int core_id) {
#if defined(__linux__)
  cpu_set_t cpuset;
  CPU_ZERO(&cpuset);
  CPU_SET(core_id, &cpuset);
  (void)pthread_setaffinity_np(pthread_self(), sizeof(cpu_set_t), &cpuset);
#else
  (void)core_id;
#endif
}

inline void benchmark_pause() noexcept {
#if defined(__GNUC__) || defined(__clang__)
#if defined(__i386__) || defined(__x86_64__)
  __asm__ __volatile__("pause" ::: "memory");
#elif defined(__aarch64__) || defined(__arm__)
  __asm__ __volatile__("yield" ::: "memory");
#else
  __asm__ __volatile__("" ::: "memory");
#endif
#elif defined(_MSC_VER) && (defined(_M_IX86) || defined(_M_X64))
  _ReadWriteBarrier();
  _mm_pause();
  _ReadWriteBarrier();
#else
  std::atomic_signal_fence(std::memory_order_seq_cst);
#endif
}

inline void benchmark_reader_wait() noexcept { benchmark_pause(); }

inline void benchmark_writer_wait() noexcept { benchmark_pause(); }

struct TestData {
  uint64_t sequence_number;
  uint64_t payload[7];
};

template <typename QueueType>
void BM_WriteOnlyThroughput(benchmark::State &state) {
  pin_thread(0);
  auto buffer = std::make_unique<QueueType>();
  TestData test_data;
  test_data.sequence_number = 0;

  for (auto _ : state) {
    auto write_guard = buffer->allocate();
    if (write_guard) {
      write_guard->emplace(test_data);
      test_data.sequence_number++;
    } else {
      // Reset if full to continue benchmark
      buffer = std::make_unique<QueueType>();
    }
  }
  state.SetBytesProcessed(state.iterations() * sizeof(TestData));
}

template <typename QueueType>
void BM_MultiReaderThroughput(benchmark::State &state) {
  pin_thread(0); // Pin writer to core 0
  const int num_readers = static_cast<int>(state.range(0));
  auto buffer = std::make_unique<QueueType>();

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
      // Map readers to avoid Core 0 (Writer) and its sibling (Core 1).
      // Writer is on 0. Sibling is 1.
      // Available: 2..15.
      // Prefer even numbers (physical cores) first: 2, 4, 6, 8, 10, 12, 14.
      // Then odds: 3, 5, ...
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
        auto *val = subscriber.poll();
        if (val) {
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
      auto write_guard = buffer->allocate();
      if (write_guard) {
        write_guard->emplace(test_data);
        test_data.sequence_number++;
        break;
      } else {
        // If full, spin.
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
