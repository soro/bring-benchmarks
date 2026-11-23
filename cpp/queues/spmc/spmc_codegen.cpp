#include "bring/queues/spmc/spmc_broadcast_queue.hpp"

#include <cstdint>

// Compile to assembly; these entry points are not timing benchmarks.
struct Payload
{
    std::uint64_t words[8];
    explicit Payload(std::uint64_t sequence) noexcept : words{sequence, sequence + 1, sequence + 2, sequence + 3, sequence + 4, sequence + 5, sequence + 6, sequence + 7} {}
};
using Queue = bring::SpmcBroadcastQueue<Payload, 16384, bring::QueueOptions{.reclamation_segments = 4, .publication_block = 8}>;

extern "C" bool spmc_write(Queue::Writer &writer, const Payload &value)
{
    return writer.try_write(value);
}
extern "C" bool spmc_emplace(Queue::Writer &writer, std::uint64_t sequence)
{
    return writer.try_emplace(sequence);
}
extern "C" bool spmc_read(Queue::Reader &reader, Payload &value)
{
    return reader.try_read(value);
}
extern "C" bool spmc_consume(Queue::Reader &reader, std::uint64_t &sequence)
{
    return reader.try_consume([&](const Payload &value) noexcept { sequence = value.words[0]; });
}
