# Cost of the two block-bounded-queue repairs

In this 2P/2C run, the median paired throughput change from applying both repairs
ranged from −0.7% to +0.9%. The unmodified upstream build failed a checksum in
5 of its 32 timing trials. Three had an incorrect timed checksum. In two others
the timed checksum matched and the warmup checksum failed. All 32 repaired and
all 32 masked timing trials passed. The four shorter diagnostic runs per
implementation also passed.

**The unrepaired column is an invalid concurrency baseline.** Its rates count
successful dequeue calls, which can return the wrong value. Each throughput
column gives the median in millions of items/s over eight rounds. The change
column gives the median of `100 × (repaired rate / unrepaired rate − 1)`
calculated within each adjacent pair. All trials are included.

| CPUs (writers first) | Reader NOPs | Unrepaired (invalid) | Repaired | Paired change | Masked MPMC | Unrepaired checksum failures |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 2,4,6,8 | 0 | 20.77 | 20.93 | +0.6% | 26.39 | 1/8 |
| 2,4,6,8 | 16 | 20.58 | 20.69 | +0.6% | 26.62 | 2/8 |
| 0,10,12,14 | 0 | 20.71 | 20.88 | +0.9% | 27.27 | 0/8 |
| 0,10,12,14 | 16 | 20.80 | 20.67 | −0.7% | 27.34 | 2/8 |

Restricting the analysis to pairs in which the upstream workload checks passed
gives +0.7%, +0.4%, +0.9%, and −0.6% in table order. Both analyses put the
effect of the repairs below 1% in each condition. The masked queue's median
rate was 27–32% above the unrepaired baseline in these same runs.

## Generated instructions

Clang 22.1.8 on x86-64 emitted the same locked `xadd` for the relaxed and
acquire producer claims. In both the unpadded and padded reader loops,
the only change on the successful path was the position of the existing
`lock inc` on the block's consumed counter. Upstream increments it before
loading the entry pointer and reading the sequence word. The repair increments
it after adding that word to the checksum. Neither repair adds a hot-path
instruction or a fence in the measured binaries. Other compilers, architectures
and clients that consume more of the payload can generate different code.

## Reproduction

Both binaries used the same harness, Clang `-O3 -DNDEBUG`, 64-byte messages,
16,384 slots, 32 slots/block and a 65,536-item warmup. Each timing trial consumed
16,777,216 items. The 0- or 16-NOP pad ran once per successful read. The runner
alternated the order of the two BBQ builds within each padding level, with four
rounds in each order. It placed the masked reference before or after each pair.
The two placements ran sequentially on the same Ryzen 7 6800-series host.

Use the [build and run instructions](../../BLOCK_BOUNDED_COMPARISON.md#measuring-the-cost-of-the-repairs).
The seeds were 20261122 for [CPUs 2,4,6,8](cpus-2-4-6-8.jsonl) and 20261123
for [CPUs 0,10,12,14](cpus-0-10-12-14.jsonl). Each raw row includes the binary
SHA-256, timing, checksum and validity fields. Both builds used upstream
revision `38a90ca258df3e924d803f284b4c0d6e944a201d`.
