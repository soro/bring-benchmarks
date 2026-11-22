#pragma once

#include <quill/core/BoundedSPSCQueue.h>

#include <bit>
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <limits>
#include <span>

namespace byte_bench
{
template <std::size_t Capacity> struct QuillByteRing
{
    using Queue = quill::detail::BoundedSPSCQueue;
    using Length = std::uint32_t;
    static_assert(std::has_single_bit(Capacity) && Capacity >= sizeof(Length));
    static_assert(Capacity - sizeof(Length) <= std::numeric_limits<Length>::max());

    struct Writer
    {
        Queue &queue;

        bool try_write(std::size_t size, auto &&fill) noexcept
        {
            if (size > Capacity - sizeof(Length))
                return false;
            const auto bytes = sizeof(Length) + size;
            const auto reservation = queue.prepare_write_reserve_cached(bytes);
            auto *frame = reservation.write_buffer;
            // Only the full prepare_write path refreshes Quill's cached reader position.
            if (!frame)
            {
                frame = queue.prepare_write(bytes);
                if (!frame)
                    return false;
            }

            const auto length = static_cast<Length>(size);
            std::memcpy(frame, &length, sizeof(length));
            fill(std::span<std::byte>{frame + sizeof(length), size});
            queue.finish_and_commit_write_reservation(reservation.writer_pos + bytes);
            return true;
        }
    };

    struct Reader
    {
        Queue &queue;

        bool try_consume(auto &&read) noexcept
        {
            const auto *frame = queue.prepare_read();
            if (!frame)
                return false;
            Length length;
            std::memcpy(&length, frame, sizeof(length));
            read(std::span<const std::byte>{frame + sizeof(length), length});
            queue.finish_read(sizeof(length) + length);
            queue.commit_read();
            return true;
        }
    };

    Queue queue{Capacity};
    Writer writer{queue};
    Reader reader{queue};

    [[nodiscard]] static QuillByteRing create() { return {}; }
};
} // namespace byte_bench
