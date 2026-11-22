# Reader padding and block-bounded-queue, 2026-11-20

Rates are millions of distinct messages delivered per second. Each cell gives
the median of five shuffled rounds, followed by the full observed range.
Every timed and diagnostic trial completed with the expected checksum. The
external rows use the pinned, repaired `RETRY_NEW` implementation described
in the [comparison protocol](../../BLOCK_BOUNDED_COMPARISON.md).

## One producer and one reader

Workers used logical CPUs 2 and 4 on separate physical cores. Capacity was
16,384 items, warmup was 65,536 items and each queue API transferred one item
per call. The 64-byte trials ran for 33,554,432 messages each. The reported
8-byte trials ran for 134,217,728 messages each to keep the fastest case above
100 ms. The earlier 33,554,432-message 8-byte trials are also in the raw data.

| Payload | Block | Queue | 0 reader NOPs | 16 reader NOPs |
| ---: | ---: | --- | ---: | ---: |
| 8 B | 8 | Banked SPSC | 502.9 (491.3–504.5) | 708.3 (706.7–719.4) |
| 8 B | 8 | Two-tier SPSC | 131.2 (130.6–131.6) | 411.4 (409.6–418.4) |
| 8 B | 8 | Broadcast SPMC, one subscriber | 128.9 (128.5–131.0) | 400.4 (397.0–401.6) |
| 8 B | 8 | block-bounded-queue | 103.1 (102.4–104.5) | 103.1 (95.5–105.8) |
| 64 B | 8 | Banked SPSC | 74.5 (73.1–75.9) | 89.1 (87.1–92.5) |
| 64 B | 8 | Two-tier SPSC | 72.0 (53.9–75.1) | 64.5 (54.6–79.8) |
| 64 B | 8 | Broadcast SPMC, one subscriber | 73.1 (71.6–74.1) | 63.8 (61.3–91.4) |
| 64 B | 8 | block-bounded-queue | 123.0 (101.6–124.1) | 121.9 (100.8–125.2) |
| 64 B | 64 | Banked SPSC | 78.1 (77.0–79.2) | 74.8 (69.0–92.9) |
| 64 B | 64 | Two-tier SPSC | 75.5 (61.4–76.5) | 74.2 (68.4–105.4) |
| 64 B | 64 | Broadcast SPMC, one subscriber | 75.3 (61.8–76.2) | 78.9 (68.1–91.6) |
| 64 B | 64 | block-bounded-queue | 131.4 (107.1–134.6) | 130.4 (123.7–132.0) |

With 8-byte messages, adding reader instructions more than tripled the two-tier
and broadcast throughput. The external queue was insensitive to the pad at this
width. With 64-byte messages it led at both block sizes, including the padded
cases. The two-tier and broadcast samples at this width have appreciable spread.
Reader speed clearly changes the workload. These runs did not collect coherence
counters or a producer–consumer distance trace to identify the cause.

## Two producers and two consumers

The 64-byte message stream was split over two consumers, with capacity 16,384
and 32 items/block. Each CPU list gives the two writers first. The second
placement used four other physical cores and a longer timed interval as a
confirmation. Both had a 65,536-item warmup.

| CPUs | Timed messages | Queue | 0 reader NOPs | 16 reader NOPs |
| --- | ---: | --- | ---: | ---: |
| 2,4,6,8 | 4,194,304 | Masked MPMC | 26.7 (19.0–26.7) | 26.9 (18.4–27.2) |
| 2,4,6,8 | 4,194,304 | block-bounded-queue | 21.1 (21.0–21.3) | 20.8 (20.7–21.0) |
| 0,10,12,14 | 16,777,216 | Masked MPMC | 27.5 (27.4–27.6) | 27.4 (27.2–27.7) |
| 0,10,12,14 | 16,777,216 | block-bounded-queue | 21.0 (20.9–21.1) | 21.0 (20.9–21.0) |

The masked candidate's median advantage was 27–31% across these four
comparisons. The short run had a low padded sample at 18.4 M/s. The longer
confirmation showed a narrower range. This comparison covers balanced 2P/2C
on one host with a shared L3. Same-side ticket contention is still present,
and scaling with more participants remains unmeasured.

## Inputs

Clang 22.1.8 compiled both implementations with `-O3 -DNDEBUG` for x86-64.
Linux reported AMD Ryzen 7 6800-series CPUs, 64-byte cache lines, a shared
16 MiB L3 and the `amd-pstate-epp` powersave governor. Frequency was allowed
to vary. There were 200 timing and 32 diagnostic trials, including the initial
8-byte trials. The [raw trials](trials.csv) retain run order, durations per
item, checksums, and diagnostic retries. The [environment record](environment.json)
contains source and binary hashes, compiler information and topology.
