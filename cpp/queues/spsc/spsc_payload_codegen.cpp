#include "bring/queues/spsc/two_tier_spsc_queue.hpp"

#include <cstdint>

// Compile one case per translation unit so GCC's identical-function folding
// cannot merge the experiments before scalar replacement runs.
// 0: const local, try_write (the benchmark's original copy path)
// 1: mutable local, try_write
// 2: mutable loop-initialized local, try_emplace(value)
// 3: mutable explicitly initialized local, try_emplace(value)
// 4: constructor arguments, try_emplace(sequence)
// 5: fill the slot through produce_batch(1, callback)
#ifndef BRING_PAYLOAD_CASE
#define BRING_PAYLOAD_CASE 0
#endif
static_assert(BRING_PAYLOAD_CASE >= 0 && BRING_PAYLOAD_CASE <= 5);

namespace
{
struct Payload
{
    std::uint64_t words[8];
};

struct ConstructedPayload
{
    std::uint64_t words[8];
    explicit ConstructedPayload(std::uint64_t sequence) noexcept
    {
        for (std::size_t i = 0; i < 8; ++i)
            words[i] = sequence + i;
    }
};

[[maybe_unused]] Payload make_payload(std::uint64_t sequence) noexcept
{
    Payload value;
    for (std::size_t i = 0; i < 8; ++i)
        value.words[i] = sequence + i;
    return value;
}

#if BRING_PAYLOAD_CASE == 4
using Value = ConstructedPayload;
#else
using Value = Payload;
#endif
using Queue = bring::TwoTierSpscQueue<Value, 16384, bring::QueueOptions{.publication_block = 4}>;
} // namespace

// Assembly probe only: requires a concurrent reader if actually executed.
extern "C" void spsc_payload_write(Queue::Writer &writer, std::uint64_t first, std::uint64_t count)
{
    for (auto sequence = first; sequence != first + count; ++sequence)
    {
#if BRING_PAYLOAD_CASE == 0
        const auto value = make_payload(sequence);
        while (!writer.try_write(value))
        {
        }
#elif BRING_PAYLOAD_CASE == 1
        auto value = make_payload(sequence);
        while (!writer.try_write(value))
        {
        }
#elif BRING_PAYLOAD_CASE == 2
        auto value = make_payload(sequence);
        while (!writer.try_emplace(value))
        {
        }
#elif BRING_PAYLOAD_CASE == 3
        auto s = sequence;
        auto value = Payload{{s, s + 1, s + 2, s + 3, s + 4, s + 5, s + 6, s + 7}};
        while (!writer.try_emplace(value))
        {
        }
#elif BRING_PAYLOAD_CASE == 4
        while (!writer.try_emplace(sequence))
        {
        }
#else
        while (!writer.produce_batch(1,
                                     [&](auto values) noexcept
                                     {
                                         for (std::size_t i = 0; i < 8; ++i)
                                             values[0].words[i] = sequence + i;
                                     }))
        {
        }
#endif
    }
}
