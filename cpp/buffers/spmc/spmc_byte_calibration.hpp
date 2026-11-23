#pragma once

#include "../byte_calibration.hpp"

namespace byte_calibration
{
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
