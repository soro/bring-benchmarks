#pragma once

#include <array>
#include <cstddef>
#include <cstdint>
#include <memory>
#include <span>
#include <stdexcept>
#include <type_traits>

extern "C"
{
#include <concurrent/aeron_spsc_rb.h>
}

namespace byte_bench
{
template <std::size_t Capacity> class AeronByteRing
{
    struct State
    {
        aeron_spsc_rb_t ring;
        alignas(AERON_CACHE_LINE_LENGTH) std::array<std::byte, Capacity + AERON_RB_TRAILER_LENGTH> storage{};

        State()
        {
            if (aeron_spsc_rb_init(&ring, storage.data(), storage.size()) != 0)
                throw std::invalid_argument("invalid Aeron SPSC ring capacity");
        }
    };

    struct Writer
    {
        aeron_spsc_rb_t &ring;

        bool try_write(std::size_t size, const auto &fill)
        {
            constexpr std::int32_t message_type = 1;
            const auto offset = aeron_spsc_rb_try_claim(&ring, message_type, size);
            if (offset < 0)
            {
                if (offset == AERON_RB_FULL)
                    return false;
                throw std::invalid_argument("invalid Aeron SPSC record");
            }

            fill(std::span{reinterpret_cast<std::byte *>(ring.buffer + offset), size});
            if (aeron_spsc_rb_commit(&ring, offset) != 0)
                throw std::logic_error("Aeron SPSC commit rejected a claimed record");
            return true;
        }
    };

    struct Reader
    {
        aeron_spsc_rb_t &ring;

        template <class Callback> bool try_consume(const Callback &consume)
        {
            const auto handle = [](std::int32_t, const void *data, std::size_t size, void *context) noexcept
            { (*static_cast<const Callback *>(context))(std::span{static_cast<const std::byte *>(data), size}); };
            // Reading just the wrap padding can advance the head without delivering a record.
            return aeron_spsc_rb_read(&ring, handle, const_cast<Callback *>(&consume), 1) == 1;
        }
    };

    struct Endpoints
    {
      private:
        std::unique_ptr<State> state = std::make_unique<State>();

      public:
        Writer writer{state->ring};
        Reader reader{state->ring};
    };

  public:
    static Endpoints create()
    {
        return {};
    }
};
} // namespace byte_bench
