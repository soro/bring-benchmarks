#pragma once

#if BRING_TANGO_ATOMIC_AVX && !defined(__AVX2__)
#error "Tuned Tango publication requires AVX2 compiler flags (e.g. -DCMAKE_CXX_FLAGS=-march=native)"
#endif

#include <tango/dcache/fd_dcache.h>
#include <tango/fctl/fd_fctl.h>
#include <tango/fseq/fd_fseq.h>
#include <tango/mcache/fd_mcache.h>

#include <cstddef>
#include <memory>
#include <span>
#include <stdexcept>
#include <vector>

namespace byte_bench
{
// Fixed membership. One Tango fragment represents one complete application record.
class TangoByteRing
{
    struct Storage;
    std::unique_ptr<Storage> storage_;

    struct alignas(64) Writer
    {
        fd_frag_meta_t *mcache;
        std::byte *dcache;
        fd_fctl_t *flow;
        unsigned long depth, mtu, wrap_at;
        unsigned long sequence = 0, chunk = 0, credits = 0;

        bool try_write(std::size_t size, const auto &fill)
        {
            if (size > mtu) [[unlikely]]
                throw std::invalid_argument("Tango payload exceeds configured MTU");
            if (credits == 0) [[unlikely]]
            {
                credits = fd_fctl_tx_cr_update(flow, credits, sequence);
                if (credits == 0)
                    return false;
            }

            auto *data = static_cast<std::byte *>(fd_chunk_to_laddr(dcache, chunk));
            fill(std::span{data, size});
#if BRING_TANGO_ATOMIC_AVX
            fd_mcache_publish_avx(mcache, depth, sequence, 0, chunk, size, fd_frag_meta_ctl(0, 1, 1, 0), 0, 0);
#else
            fd_mcache_publish(mcache, depth, sequence, 0, chunk, size, fd_frag_meta_ctl(0, 1, 1, 0), 0, 0);
#endif
            chunk = fd_dcache_compact_next(chunk, size, 0, wrap_at);
            sequence = fd_seq_inc(sequence, 1);
            --credits;
            return true;
        }
    };

    struct alignas(64) Reader
    {
        const fd_frag_meta_t *mcache;
        const std::byte *dcache;
        unsigned long *fseq;
        unsigned long depth, credit_mask;
        unsigned long sequence = 0, last_returned = 0;

        bool try_consume(const auto &consume)
        {
            const auto &meta = mcache[fd_mcache_line_idx(sequence, depth)];
            const auto found = fd_frag_meta_seq_query(&meta);
            if (found != sequence)
            {
                if (fd_seq_diff(found, sequence) > 0) [[unlikely]]
                    throw std::logic_error("reliable Tango receiver was overrun");
                if (last_returned != sequence)
                    return_credits();
                return false;
            }

            // Only inspect fields after observing the published sequence. Withholding
            // this reader's credit pins both the descriptor and the borrowed bytes.
            const auto *data = static_cast<const std::byte *>(fd_chunk_to_laddr_const(dcache, meta.chunk));
            consume(std::span{data, static_cast<std::size_t>(meta.sz)});
            sequence = fd_seq_inc(sequence, 1);
            if ((sequence & credit_mask) == 0)
                return_credits();
            return true;
        }

      private:
        void return_credits()
        {
            fd_fctl_rx_cr_return(fseq, sequence);
            last_returned = sequence;
        }
    };

    TangoByteRing(std::size_t capacity, std::size_t mtu, std::size_t reader_count, std::size_t depth_override);

  public:
#if BRING_TANGO_ATOMIC_AVX
    static constexpr auto publisher_mode = "avx";
#else
    static constexpr auto publisher_mode = "scalar";
#endif

    static TangoByteRing create(std::size_t capacity, std::size_t mtu, std::size_t reader_count, std::size_t depth_override = 0)
    {
        return TangoByteRing(capacity, mtu, reader_count, depth_override);
    }
    ~TangoByteRing();

    Writer writer;
    std::vector<Reader> readers;
    // Native object footprints include the dcache and mcache headers, fctl, and
    // each reader's fseq. The benchmark's local endpoint handles are excluded.
    std::size_t dcache_bytes, mcache_depth, allocated_bytes;
};
} // namespace byte_bench
