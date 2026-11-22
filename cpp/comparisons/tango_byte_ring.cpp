#include "tango_byte_ring.hpp"

#include <algorithm>
#include <bit>
#include <cstdlib>
#include <limits>
#include <type_traits>
#include <utility>

namespace byte_bench
{
namespace
{
// A Tango join can point into the middle of its allocation. Leave returns the
// original address and delete releases the formatted object before free.
template <auto Leave, auto Delete> struct DropJoin
{
    void operator()(auto *join) const noexcept
    {
        std::free(Delete(Leave(join)));
    }
};

template <auto Join, auto Leave, auto Delete, class Format> auto make_object(std::size_t alignment, std::size_t bytes, Format format)
{
    using Joined = std::remove_pointer_t<decltype(Join(nullptr))>;
    if (!bytes)
        throw std::invalid_argument("invalid Tango object footprint");
    std::unique_ptr<void, decltype(&std::free)> memory(std::aligned_alloc(alignment, bytes), &std::free);
    if (!memory)
        throw std::bad_alloc();
    if (!format(memory.get()))
        throw std::runtime_error("Tango object initialization failed");
    auto *joined = Join(memory.get());
    if (!joined)
    {
        Delete(memory.get());
        throw std::runtime_error("Tango join failed");
    }
    memory.release();
    return std::unique_ptr<Joined, DropJoin<Leave, Delete>>(joined);
}

std::size_t choose_depth(std::size_t capacity, std::size_t mtu, std::size_t requested)
{
    if (!mtu || mtu > std::numeric_limits<unsigned short>::max())
        throw std::invalid_argument("Tango MTU must fit a nonzero fragment length");
    if (requested)
    {
        if (!std::has_single_bit(requested))
            throw std::invalid_argument("Tango depth must be a power of two");
        return requested;
    }

    // Upstream compact layout reserves one in-progress fragment and room to wrap.
    const auto slots = capacity / FD_DCACHE_SLOT_FOOTPRINT(mtu);
    if (slots < 3)
        throw std::invalid_argument("Tango dcache is too small for its MTU");
    return std::bit_floor(slots - 2);
}
} // namespace

struct TangoByteRing::Storage
{
    std::size_t depth, data_bytes, footprint;
    std::unique_ptr<fd_frag_meta_t, DropJoin<fd_mcache_leave, fd_mcache_delete>> mcache;
    std::unique_ptr<unsigned char, DropJoin<fd_dcache_leave, fd_dcache_delete>> dcache;
    std::unique_ptr<fd_fctl_t, DropJoin<fd_fctl_leave, fd_fctl_delete>> flow;
    std::vector<std::unique_ptr<unsigned long, DropJoin<fd_fseq_leave, fd_fseq_delete>>> progress;

    Storage(std::size_t capacity, std::size_t mtu, std::size_t count, std::size_t requested) : depth(choose_depth(capacity, mtu, requested))
    {
        if (!count || count > FD_FCTL_RX_MAX_MAX)
            throw std::invalid_argument("invalid Tango receiver count");

        const auto required = fd_dcache_req_data_sz(mtu, depth, 1, 1);
        data_bytes = std::max(capacity, required);
        if (!required || data_bytes / FD_CHUNK_SZ > std::numeric_limits<unsigned int>::max())
            throw std::invalid_argument("Tango dcache exceeds chunk address range");

        const auto mbytes = fd_mcache_footprint(depth, 0);
        const auto dbytes = fd_dcache_footprint(data_bytes, 0);
        const auto fbytes = fd_fctl_footprint(count);
        footprint = mbytes + dbytes + fbytes + count * fd_fseq_footprint();

        mcache = make_object<fd_mcache_join, fd_mcache_leave, fd_mcache_delete>(fd_mcache_align(), mbytes, [&](void *p) { return fd_mcache_new(p, depth, 0, 0); });
        dcache = make_object<fd_dcache_join, fd_dcache_leave, fd_dcache_delete>(fd_dcache_align(), dbytes, [&](void *p) { return fd_dcache_new(p, data_bytes, 0); });
        if (!fd_dcache_compact_is_safe(dcache.get(), dcache.get(), mtu, depth))
            throw std::invalid_argument("unsafe Tango compact dcache geometry");

        flow = make_object<fd_fctl_join, fd_fctl_leave, fd_fctl_delete>(fd_fctl_align(), fbytes, [&](void *p) { return fd_fctl_new(p, count); });
        progress.reserve(count);
        for (std::size_t index = 0; index < count; ++index)
        {
            auto seq = make_object<fd_fseq_join, fd_fseq_leave, fd_fseq_delete>(fd_fseq_align(), fd_fseq_footprint(), [](void *p) { return fd_fseq_new(p, 0); });
            auto *slow_count = static_cast<unsigned long *>(fd_fseq_app_laddr(seq.get()));
            if (!fd_fctl_cfg_rx_add(flow.get(), depth, seq.get(), slow_count))
                throw std::runtime_error("failed to configure Tango receiver");
            progress.push_back(std::move(seq));
        }
        // Query receivers on exhaustion. One credit suffices to resume publication.
        if (!fd_fctl_cfg_done(flow.get(), 1, depth, 1, 1))
            throw std::runtime_error("failed to configure Tango flow control");
    }
};

TangoByteRing::TangoByteRing(std::size_t capacity, std::size_t mtu, std::size_t count, std::size_t depth_override)
    : storage_(std::make_unique<Storage>(capacity, mtu, count, depth_override)),
      dcache_bytes(storage_->data_bytes), mcache_depth(storage_->depth), allocated_bytes(storage_->footprint)
{
    auto *data = storage_->dcache.get();
    writer = {storage_->mcache.get(), reinterpret_cast<std::byte *>(data), storage_->flow.get(),
              mcache_depth, mtu, fd_dcache_compact_wmark(data, data, mtu)};
    // Return credits at least eight times per ring lap and at most every 64 records.
    const auto batch = std::clamp(mcache_depth / 8, std::size_t{1}, std::size_t{64});
    readers.reserve(count);
    for (const auto &seq : storage_->progress)
        readers.push_back({writer.mcache, writer.dcache, seq.get(), mcache_depth, batch - 1});
}

TangoByteRing::~TangoByteRing() = default;
} // namespace byte_bench
