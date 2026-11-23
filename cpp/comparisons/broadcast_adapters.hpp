#pragma once

#include "broadcast_harness.hpp"

#include <stdexcept>
#include <utility>

namespace broadcast_bench
{
template <typename Queue> class SpmcAdapter
{
    typename Queue::Endpoints instance_ = Queue::create();

  public:
    static constexpr std::size_t ring_slots = Queue::capacity;

    explicit SpmcAdapter(std::size_t) {}
    auto subscribe(std::size_t)
    {
        auto reader = instance_.subscriptions.try_subscribe();
        if (!reader)
            throw std::runtime_error("reader registration failed before publication");
        return std::move(*reader);
    }
    bool try_write(const Payload &value)
    {
        return instance_.writer.try_write(value);
    }
};
} // namespace broadcast_bench
