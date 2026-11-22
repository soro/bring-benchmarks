#pragma once

// Legacy SPSC comparison utilities. Broadcasts use broadcast_benchmark.hpp.
#include "broadcast_harness.hpp"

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

using TestData = broadcast_bench::Payload;
