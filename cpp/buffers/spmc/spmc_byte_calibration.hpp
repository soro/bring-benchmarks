#pragma once

#include "../byte_workload.hpp"

#include <algorithm>
#include <array>
#include <charconv>
#include <cstddef>
#include <cstdint>
#include <stdexcept>
#include <string_view>
#include <type_traits>

#if defined(__linux__)
#include <dlfcn.h>
#include <link.h>
#endif

namespace byte_calibration
{
using Schedule = std::array<unsigned, 16>;
inline constexpr unsigned max_nops = 1024;

inline Schedule parse_schedule(std::string_view s)
{
    Schedule padding{};
    std::size_t phase = 0;
    for (;;)
    {
        const auto comma = s.find(',');
        const auto part = s.substr(0, comma);
        unsigned nops = 0;
        const auto [end, error] = std::from_chars(part.data(), part.data() + part.size(), nops);
        if (phase == padding.size() || error != std::errc{} || end != part.data() + part.size() || nops > max_nops)
            throw std::invalid_argument("--padding-schedule needs one or 16 counts between 0 and 1024");
        padding[phase++] = nops;
        if (comma == s.npos)
            break;
        s.remove_prefix(comma + 1);
    }
    if (phase == 1)
        padding.fill(padding.front());
    else if (phase != padding.size())
        throw std::invalid_argument("--padding-schedule needs one or 16 counts");
    return padding;
}

#if (defined(__GNUC__) || defined(__clang__)) && (defined(__x86_64__) || defined(__aarch64__))
inline constexpr bool supported = true;
#else
inline constexpr bool supported = false;
#endif

// Enter a run of NOPs at the offset for this phase. The same binary and
// machine-code reader execute every candidate schedule, including all zeros.
// The lookup and indirect branch belong to the measured reader instructions.
inline void pad(unsigned nops) noexcept
{
#if (defined(__GNUC__) || defined(__clang__)) && defined(__x86_64__)
    std::uintptr_t dest;
    asm volatile("lea 1f(%%rip),%0\n\tsub %1,%0\n\tjmp *%0\n\t.rept %c2\n\tnop\n\t.endr\n1:"
                 : "=&r"(dest) : "r"(static_cast<std::uintptr_t>(nops)), "i"(max_nops) : "cc");
#elif (defined(__GNUC__) || defined(__clang__)) && defined(__aarch64__)
    std::uintptr_t dest;
    asm volatile("adr %0,1f\n\tsub %0,%0,%1,lsl #2\n\tbr %0\n\t.rept %c2\n\tnop\n\t.endr\n1:"
                 : "=&r"(dest) : "r"(static_cast<std::uintptr_t>(nops)), "i"(max_nops));
#else
    (void)nops;
#endif
}

// The tagged glibc 2.43 memcpy on Zen 3 has two paths differing by two
// retired instructions for the 504, 1015 and 4088-byte copies in these traces.
inline unsigned copy_class(std::uintptr_t payload, std::size_t size, std::uint64_t sequence) noexcept
{
    const auto source = reinterpret_cast<std::uintptr_t>(byte_workload::pattern.data() + (sequence & 255u));
    return (size > 260u) & (((payload + sizeof(std::uint32_t) - source) & 0xf00u) != 0u);
}

template <bool Validate, bool CorrectCopy>
[[gnu::noinline]] bool consume(auto &reader, const byte_workload::Trace &sizes, std::uint64_t first,
                               std::uint64_t count, const Schedule &padding)
{
    return byte_workload::consume_loop<Validate,true>(reader, sizes, first, count,
        [&](std::uint64_t seq, std::span<const std::byte> payload) noexcept {
            auto nops = padding[seq & 15];
            if constexpr (CorrectCopy)
                nops += 2 * copy_class(reinterpret_cast<std::uintptr_t>(payload.data()), payload.size(), seq);
            pad(nops);
        });
}

template <bool Validate, unsigned Nops, typename Reader>
[[gnu::noinline]] bool consume_constant(Reader &reader, const byte_workload::Trace &sizes,
                                        std::uint64_t first, std::uint64_t count)
{
    return byte_workload::consume_loop<Validate, true>(reader, sizes, first, count,
        [](std::uint64_t, std::span<const std::byte>) noexcept {
#if (defined(__GNUC__) || defined(__clang__)) && (defined(__x86_64__) || defined(__aarch64__))
            // Keep the same compiler barrier at N=0 and N>0. Removing the
            // zero-count asm changes the unpadded loop's register allocation.
            asm volatile(".rept %c0\n\tnop\n\t.endr" : : "i"(Nops));
#endif
        });
}

// Debugger markers bracket real calls to the same noinline produce/consume
// specializations used by the threaded benchmark.
extern "C" void bring_calibration_marker(unsigned phase);

inline std::uintptr_t elf_load_bias() noexcept
{
    std::uintptr_t bias = 0;
#if defined(__linux__)
    dl_iterate_phdr([](dl_phdr_info *info, std::size_t, void *out) {
        if (info->dlpi_name[0]) return 0;
        *static_cast<std::uintptr_t *>(out) = info->dlpi_addr;
        return 1;
    }, &bias);
#endif
    return bias;
}

inline std::uintptr_t memcpy_offset() noexcept
{
#if defined(__linux__)
    auto *resolved = dlsym(RTLD_DEFAULT, "memcpy");
    Dl_info lib{};
    if (resolved && dladdr(resolved, &lib))
        return reinterpret_cast<std::uintptr_t>(resolved) - reinterpret_cast<std::uintptr_t>(lib.dli_fbase);
#endif
    return 0;
}

struct ProbeResult
{
    bool valid;
    std::uintptr_t writer_function, reader_function, marker_function, observed_payload;
};

// Large pitches leave room for 48 records inside the pinned portion of the arena.
inline unsigned probe_backlog(const byte_workload::Trace &sizes) noexcept
{
    return std::ranges::max(sizes) > 4092 ? 48u : 96u;
}

template <unsigned FixedPadding>
ProbeResult probe(auto &writer, auto &reader, const byte_workload::Trace &sizes, std::uint64_t first,
                  const Schedule *schedule, bool correct_copy,
                  decltype(&byte_workload::consume<false, FixedPadding, true, std::remove_reference_t<decltype(reader)>>) uniform)
{
    using Writer = std::remove_reference_t<decltype(writer)>;
    using Reader = std::remove_reference_t<decltype(reader)>;
    const auto bias = elf_load_bias();
    auto address = [bias](auto fn) { return reinterpret_cast<std::uintptr_t>(fn) - bias; };
    ProbeResult result{true, address(&byte_workload::produce<true,Writer>),
                      address(&byte_workload::consume<false,FixedPadding,true,Reader>), address(&bring_calibration_marker), 0};
    if (uniform)
        result.reader_function = address(uniform);
    else if (schedule)
        result.reader_function = correct_copy
            ? address(&consume<false,true,Reader>)
            : address(&consume<false,false,Reader>);

    // Retire old records in bounded batches. The pointer for record zero fixes
    // the actual allocation's alignment for the address-class reconstruction.
    auto drain_prefix = [&](std::uint64_t at) {
        if (at)
            return byte_workload::consume<false, 0, true>(reader, sizes, at, 16);
        const bool found = reader.try_consume([&](std::span<const std::byte> bytes) noexcept {
            result.observed_payload = reinterpret_cast<std::uintptr_t>(bytes.data());
        });
        return found && byte_workload::consume<false, 0, true>(reader, sizes, 1, 15);
    };
    // The usual 96-record backlog keeps the measured region away from both
    // endpoints. Large pitch probes must leave room for the pinned segment.
    const bool compact_probe = probe_backlog(sizes) == 48;
    const unsigned lead = compact_probe ? 0 : 16;
    const unsigned trail = compact_probe ? 0 : 32;
    for (std::uint64_t at = 0; at < first - lead; at += 16)
    {
        byte_workload::produce<true>(writer, sizes, at, 16);
        if (!drain_prefix(at))
        {
            result.valid = false;
            return result;
        }
    }
    if (lead) byte_workload::produce<true>(writer, sizes, first - lead, lead);
    bring_calibration_marker(1);
    byte_workload::produce<true>(writer, sizes, first, 48);
    bring_calibration_marker(2);
    if (trail) byte_workload::produce<true>(writer, sizes, first + 48, trail);
    if (lead && !drain_prefix(first - lead))
    {
        result.valid = false;
        return result;
    }
    bring_calibration_marker(3);
    if (uniform)
        result.valid = uniform(reader, sizes, first, 48);
    else if (schedule && correct_copy)
        result.valid = consume<false,true>(reader, sizes, first, 48, *schedule);
    else if (schedule)
        result.valid = consume<false,false>(reader, sizes, first, 48, *schedule);
    else
        result.valid = byte_workload::consume<false, FixedPadding, true>(reader, sizes, first, 48);
    bring_calibration_marker(4);
    if (trail) result.valid &= byte_workload::consume<false, 0, true>(reader, sizes, first + 48, trail);
    return result;
}

// Both benchmark layouts have a deterministic pitch. The packed arena wraps
// at a segment when a complete frame would not fit. Compact dcache wraps when
// the next start would leave less than one maximum-sized native slot.
inline std::array<unsigned,48> copy_classes(const byte_workload::Trace &sizes, std::uint64_t first,
                                            std::uintptr_t base, std::size_t capacity, std::size_t segments)
{
    auto slot_size = [](std::size_t n) { return (n + 127u) & ~std::size_t{127}; };
    const auto mtu = *std::max_element(sizes.begin(), sizes.end());
    const auto segment_size = segments ? capacity / segments : capacity;
    const auto last_start = capacity - slot_size(mtu);
    std::array<unsigned,48> classes{};
    std::size_t offset = 0;
    for (std::uint64_t seq = 0; seq < first + classes.size(); ++seq)
    {
        const auto size = sizes[seq % sizes.size()];
        if (segments && offset + 4 + size > segment_size)
            offset = 0; // The benchmark uses 4 KiB-aligned segment pitches.
        if (seq >= first)
            classes[seq - first] = copy_class(base + offset, size, seq);
        offset += segments ? size + 4 : slot_size(size);
        if (!segments && offset > last_start)
            offset = 0;
    }
    return classes;
}

// Inline records align the following header and reserve physical sentinel
// storage outside the logical capacity. At a handoff this also changes
// which low address bits the libc copy observes.
inline std::array<unsigned,48> inline_copy_classes(const byte_workload::Trace &sizes, std::uint64_t first,
    std::uintptr_t base, std::size_t capacity, std::size_t segments, std::size_t segment_stride)
{
    const auto logical_size = capacity / segments;
    std::array<unsigned,48> classes{};
    std::size_t offset = 0;
    std::size_t segment = 0;
    for (std::uint64_t seq = 0; seq < first + classes.size(); ++seq)
    {
        const auto size = sizes[seq % sizes.size()];
        if (offset + sizeof(std::uint32_t) + size > logical_size)
        {
            segment = (segment + 1) % segments;
            offset = 0;
        }
        if (seq >= first)
            classes[seq - first] = copy_class(base + segment * segment_stride + offset, size, seq);
        offset += sizeof(std::uint32_t) + ((size + 3u) & ~std::size_t{3});
    }
    return classes;
}
} // namespace byte_calibration
