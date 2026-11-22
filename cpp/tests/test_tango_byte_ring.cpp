#include "../comparisons/tango_byte_ring.hpp"

#include <algorithm>
#include <array>
#include <cstddef>
#include <exception>
#include <iostream>
#include <span>
#include <stdexcept>

namespace
{
constexpr std::array<std::size_t, 3> sizes{73, 129, 247};
constexpr std::size_t depth = 8;

void require(bool condition, const char *message)
{
    if (!condition)
        throw std::runtime_error(message);
}

void check_record(std::span<const std::byte> data, std::size_t sequence)
{
    require(data.size() == sizes[sequence % sizes.size()], "wrong record length");
    const auto expected = static_cast<std::byte>(sequence & 0xffu);
    require(std::ranges::all_of(data, [expected](auto byte) { return byte == expected; }), "corrupted or out-of-order record");
}

void check_stalled_borrow()
{
    auto ring = byte_bench::TangoByteRing::create(512, sizes.back(), 2, depth);
    require(ring.mcache_depth == depth && ring.dcache_bytes == (depth + 2) * 256, "incorrect compact geometry for forced depth");

    const auto publish = [&](std::size_t sequence)
    {
        const auto fill = [sequence](auto data) { std::ranges::fill(data, static_cast<std::byte>(sequence & 0xffu)); };
        require(ring.writer.try_write(sizes[sequence % sizes.size()], fill), "writer failed with a free descriptor");
    };
    const auto receive = [&](std::size_t reader, std::size_t sequence)
    {
        require(ring.readers[reader].try_consume([&](auto data) { check_record(data, sequence); }), "missing record");
    };

    for (std::size_t first = 0; first < 100 * (depth + 1); first += depth + 1)
    {
        publish(first);
        receive(0, first);

        // Run the producer and the fast reader while the slow reader still owns
        // its first record. Variable lengths wrap the dcache independently of the mcache.
        const auto hold = [&](auto borrowed)
        {
            check_record(borrowed, first);
            for (auto sequence = first + 1; sequence < first + depth; ++sequence)
            {
                publish(sequence);
                receive(0, sequence);
            }
            const auto unexpected_fill = [](auto) { throw std::runtime_error("writer reused storage during a borrow"); };
            require(!ring.writer.try_write(sizes.back(), unexpected_fill), "writer accepted a record while full");
            check_record(borrowed, first);
        };
        require(ring.readers[1].try_consume(hold), "slow reader missed a record");

        // With depth eight this receiver returns one credit per callback. Resume
        // immediately and verify every queued record, including the recycled slot.
        publish(first + depth);
        receive(0, first + depth);
        for (auto sequence = first + 1; sequence <= first + depth; ++sequence)
            receive(1, sequence);
    }
}
} // namespace

int main()
{
    try
    {
        check_stalled_borrow();
    }
    catch (const std::exception &error)
    {
        std::cerr << error.what() << '\n';
        return 1;
    }
}
