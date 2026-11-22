#pragma once

#include "../reader_padding.hpp"

#include <array>
#ifdef BRING_SPMC_BYTE_BENCHMARK
#include <charconv>
#endif
#include <cstddef>
#include <cstdint>
#include <cstring>
#include <numeric>
#include <span>
#include <stdexcept>
#include <string_view>
#include <type_traits>

namespace byte_workload
{
using Trace = std::array<std::size_t, 16>;
#ifdef BRING_SPMC_BYTE_BENCHMARK
// Encoded pitches include the four-byte length field.
inline constexpr std::size_t max_pitch = 8193;
#endif
inline Trace frame_sizes(std::string_view name)
{
    Trace sizes{};
    if (name == "small")
        sizes.fill(4); // Eight encoded bytes per frame.
    else if (name == "alias")
        sizes.fill(508); // A 512-byte pitch aliases a selector that only uses bits 6 through 8.
    else if (name == "mixed")
        sizes = {8, 65, 16, 251, 8, 13, 60, 4092, 29, 8, 508, 61, 124, 9, 1019, 31};
#ifdef BRING_SPMC_BYTE_BENCHMARK
    else if (name == "size-burst")
    {
        sizes.fill(4);
        sizes[14] = sizes[15] = 4092;
    }
    else if (name.starts_with("pitch-"))
    {
        name.remove_prefix(6);
        std::size_t pitch = 0;
        const auto [end, error] = std::from_chars(name.data(), name.data() + name.size(), pitch);
        if (error != std::errc{} || end != name.data() + name.size() || pitch < 8 || pitch > max_pitch)
            throw std::invalid_argument("pitch-N requires an encoded frame size from 8 through 8193 bytes");
        sizes.fill(pitch - sizeof(std::uint32_t));
    }
    else
        throw std::invalid_argument("--trace must be small, mixed, alias, size-burst or pitch-N");
#else
    else
        throw std::invalid_argument("--trace must be small, mixed or alias");
#endif
    return sizes;
}

inline std::uint64_t payload_bytes(const Trace &sizes, std::uint64_t first, std::uint64_t count)
{
    const auto per_cycle = std::accumulate(sizes.begin(), sizes.end(), std::uint64_t{0});
    auto total = count / sizes.size() * per_cycle;
    for (std::uint64_t i = 0; i < count % sizes.size(); ++i)
        total += sizes[(first + i) % sizes.size()];
    return total;
}

// Vary every record's contents without generating a large trace or allocating per write.
inline constexpr auto pattern = [] {
#ifdef BRING_SPMC_BYTE_BENCHMARK
    std::array<std::byte, max_pitch - sizeof(std::uint32_t) + 255> bytes{};
#else
    std::array<std::byte, 4092 + 255> bytes{};
#endif
    for (std::size_t i = 0; i < bytes.size(); ++i)
        bytes[i] = static_cast<std::byte>((i * 31u + (i >> 7)) & 255u);
    return bytes;
}();

// Keep one compiled writer loop per queue across all reader-padding settings.
template <bool MarkIterations = false>
[[gnu::noinline]] void produce(auto &writer, const Trace &sizes, std::uint64_t first, std::uint64_t count)
{
    for (auto seq = first; seq < first + count; ++seq)
    {
#if defined(__ELF__) && (defined(__clang__) || defined(__GNUC__))
        if constexpr (MarkIterations)
            asm volatile(".local bring_cal_writer_iter_%=\nbring_cal_writer_iter_%=:" : : "r"(seq));
#endif
        const auto size = sizes[seq % sizes.size()];
        const auto wire_seq = static_cast<std::uint32_t>(seq); // CLI bounds keep warmup + items below 2^32.
        const auto fill = [&](std::span<std::byte> bytes) noexcept {
            std::memcpy(bytes.data(), &wire_seq, sizeof(wire_seq));
            if (size > sizeof(wire_seq))
                std::memcpy(bytes.data() + sizeof(wire_seq), pattern.data() + (seq & 255u), size - sizeof(wire_seq));
        };
        while (!writer.try_write(size, fill))
        {
        }
    }
}

template <bool Validate, bool MarkIterations>
[[gnu::always_inline]] inline bool consume_loop(auto &reader, const Trace &sizes, std::uint64_t first,
                                               std::uint64_t count, const auto &pad)
{
    std::uint64_t checksum = 0;
    bool valid = true;
    for (auto seq = first; seq < first + count; ++seq)
    {
#if defined(__ELF__) && (defined(__clang__) || defined(__GNUC__))
        if constexpr (MarkIterations)
            asm volatile(".local bring_cal_reader_iter_%=\nbring_cal_reader_iter_%=:" : : "r"(seq));
#endif
        const auto read = [&](std::span<const std::byte> bytes) noexcept {
            std::uint32_t value;
            if (bytes.size() < sizeof(value))
            {
                valid = false;
                return;
            }
            std::memcpy(&value, bytes.data(), sizeof(value));
            checksum += value;
            if constexpr (Validate)
            {
                const auto size = sizes[seq % sizes.size()];
                valid &= value == seq && bytes.size() == size &&
                         std::memcmp(bytes.data() + sizeof(value), pattern.data() + (seq & 255u), size - sizeof(value)) == 0;
            }
            // Keep the historical SPSC instruction path for its fixed padding.
            // Its calibration depends on inserting the instructions directly in this callback.
            if constexpr (MarkIterations)
                pad(seq, bytes);
            else
                reader_padding<std::remove_cvref_t<decltype(pad)>::value>();
        };
        while (!reader.try_consume(read))
        {
        }
    }
    return valid && checksum == count * first + count * (count - 1) / 2;
}

template <bool Validate, unsigned Padding, bool MarkIterations = false>
[[gnu::noinline]] bool consume(auto &reader, const Trace &sizes, std::uint64_t first, std::uint64_t count)
{
    if constexpr (!MarkIterations)
        return consume_loop<Validate, false>(reader, sizes, first, count, std::integral_constant<unsigned, Padding>{});
    else
        return consume_loop<Validate, MarkIterations>(reader, sizes, first, count,
            [](std::uint64_t, std::span<const std::byte>) noexcept { reader_padding<Padding>(); });
}

} // namespace byte_workload
