#pragma once

// The pinned Bring revision predates the broadcast-specific public name.
#if __has_include("bring/queues/spmc/spmc_broadcast_queue.hpp")
#include "bring/queues/spmc/spmc_broadcast_queue.hpp"

namespace broadcast_bench
{
using bring::SpmcBroadcastQueue;
} // namespace broadcast_bench
#else
#include "bring/queues/spmc/spmc_queue.hpp"

#include <cstddef>

namespace broadcast_bench
{
template <typename T, std::size_t Capacity, bring::QueueOptions Options = {}>
using SpmcBroadcastQueue = bring::SpmcQueue<T, Capacity, Options>;
} // namespace broadcast_bench
#endif
