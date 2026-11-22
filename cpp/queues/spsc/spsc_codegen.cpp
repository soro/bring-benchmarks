#include "bring/queues/spsc/banked_spsc_queue.hpp"
#include "bring/queues/spsc/two_tier_spsc_queue.hpp"

#include <cstdint>

struct Payload
{
    std::uint64_t words[8];
};

#ifndef BRING_SPSC_BLOCK_SIZE
#define BRING_SPSC_BLOCK_SIZE 4
#endif

constexpr bring::QueueOptions geometry{.reclamation_segments = 4, .publication_block = BRING_SPSC_BLOCK_SIZE};
using Queue = bring::BankedSpscQueue<Payload, 16384, geometry>;
using Dual = bring::TwoTierSpscQueue<Payload, 16384, geometry>;
using Single = bring::detail::BasicSpscQueue<Payload, 16384, geometry, 1>;

extern "C"
{
    bool spsc_write(Queue::Writer &writer, const Payload &value) noexcept
    {
        return writer.try_write(value);
    }
    bool spsc_read(Queue::Reader &reader, std::uint64_t &checksum) noexcept
    {
        return reader.try_consume(
            [&](const Payload &value) noexcept
            {
                for (const auto word : value.words)
                    checksum += word;
            });
    }
}

// Matched one-word consumption for the publication comparison. The original
// spsc_read above deliberately retains its full-payload checksum workload.
#define BRING_COMPARISON_PROBES(Name, Type)                                                        \
    extern "C" bool Name##_write(Type::Writer &writer, const Payload &value) noexcept              \
    {                                                                                              \
        return writer.try_write(value);                                                            \
    }                                                                                              \
    extern "C" bool Name##_read(Type::Reader &reader, std::uint64_t &sum) noexcept                 \
    {                                                                                              \
        return reader.try_consume([&](const Payload &value) noexcept { sum += value.words[0]; });  \
    }                                                                                              \
    extern "C" std::size_t Name##_write_batch(Type::Writer &writer,                                \
                                              std::span<const Payload> values) noexcept            \
    {                                                                                              \
        return writer.write_batch(values);                                                         \
    }

BRING_COMPARISON_PROBES(banked, Queue)
BRING_COMPARISON_PROBES(dual, Dual)
BRING_COMPARISON_PROBES(single, Single)
#undef BRING_COMPARISON_PROBES
