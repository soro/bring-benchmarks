# Caching segment bases in the SPSC byte ring

Caching traded a small loss on four-byte payloads with an unpadded reader for
a gain with a padded reader. The matched reader beat the original by **3.9%**
on both placements. Neither the mixed-size trace nor the 508-byte trace showed
a repeatable throughput gain across placements and padding modes.

## Throughput

Median millions of records per second over 12 rounds. The byte-indexed control
uses a 64-byte stride. The last two columns compare cached with original
record banking within each round. The percentage is the median of the 12
paired percentage changes. Taking the ratio of the two displayed medians can
give a different number.

| CPUs, writer/reader | Payload | Reader padding | Single | Byte | Original | Cached | Aeron C | Quill | Paired change | Cached wins |
| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2/4 | 4 B | 0 | 354.7 | 362.6 | 343.6 | 328.9 | 155.3 | 531.7 | −4.6% | 1/12 |
| 2/4 | 4 B | 16 | 511.4 | 497.8 | 305.4 | 335.9 | 164.3 | 540.2 | +10.3% | 11/12 |
| 2/4 | 4 B | Writer + 1 | 359.1 | 369.4 | 319.5 | 332.8 | 154.7 | 488.7 | +3.9% | 8/12 |
| 2/4 | Mixed | 0 | 59.0 | 69.1 | 60.8 | 59.1 | 72.4 | 57.2 | −1.4% | 4/12 |
| 2/4 | Mixed | 16 | 59.4 | 69.9 | 60.9 | 59.4 | 71.0 | 61.0 | −3.2% | 2/12 |
| 2/4 | 508 B | 0 | 41.9 | 39.1 | 48.6 | 48.2 | 37.1 | 42.6 | −0.4% | 5/12 |
| 2/4 | 508 B | 16 | 41.6 | 39.2 | 49.9 | 48.8 | 37.0 | 42.4 | −2.8% | 1/12 |
| 0/10 | 4 B | 0 | 345.8 | 357.8 | 332.6 | 318.6 | 148.2 | 526.6 | −4.5% | 3/12 |
| 0/10 | 4 B | 16 | 462.8 | 406.2 | 303.8 | 330.9 | 147.8 | 536.9 | +9.1% | 11/12 |
| 0/10 | 4 B | Writer + 1 | 347.4 | 360.4 | 312.1 | 326.2 | 156.3 | 475.5 | +3.9% | 9/12 |
| 0/10 | Mixed | 0 | 55.9 | 65.9 | 58.1 | 58.1 | 67.5 | 56.6 | +1.2% | 7/12 |
| 0/10 | Mixed | 16 | 58.2 | 70.1 | 58.8 | 58.5 | 66.8 | 56.6 | 0.0% | 6/12 |
| 0/10 | 508 B | 0 | 41.2 | 39.4 | 48.2 | 47.5 | 36.5 | 40.2 | −0.8% | 4/12 |
| 0/10 | 508 B | 16 | 40.6 | 39.0 | 47.8 | 48.0 | 36.3 | 39.6 | −0.5% | 4/12 |

The single largest gain, 10.3% at 16 NOPs on CPUs 2 and 4, came mainly
from the original ring slowing as reader work increased. Across the three
four-byte workloads the original medians ranged from 305.4 to 343.6 M/s.
The cached medians were closer together at 328.9 to 335.9 M/s. Quill led
all six tiny cases. On 508-byte records both record-banked versions beat the
other queues in all four combinations of placement and padding by median
throughput. [CPUs 2 and 4](cpus-2-4.jsonl) · [CPUs 0 and 10](cpus-0-10.jsonl)

## Tiny-record instruction counts

The writer and reader each keep a pointer to the current segment's bytes and
a pointer to its publication metadata. They refresh these pointers when
crossing a segment boundary, once per 32,768 four-byte payloads in this
configuration. The original record-banked queue computes those addresses from
the segment number. Both variants publish each individual record, use the
same memory orders and reclaim whole segments. Both writers and both readers
occupy 64 bytes on this x86-64 build.

The counts below come from the timed paths in the final executable. A writer
has space and stays within its segment. A reader consumes one four-byte
payload with published data available. Quill uses its cached writer cursor and
defers its credit update. Aeron's count includes its internal capacity helper,
call, and return. Each count includes the common payload and benchmark loop
instructions. The harness calls the compiled writer and reader loop once per
phase so the writer machine code is identical across a queue's padding modes.
Earlier binaries allowed the compiler to inline separate copies of the writer
into each benchmark case. Use the original and cached rows from this run for
paired comparisons.

| Queue | Writer | Reader, no pad | Reader, 16 NOPs | NOPs for writer + 1 | Matched reader |
| --- | ---: | ---: | ---: | ---: | ---: |
| Bring single bank | 27 | 21 | 40 | 4 | 28 |
| Bring byte banking, 64 B stride | 33 | 23 | 42 | 8 | 34 |
| Bring record banking | 34 | 22 | 40 | 11 | 35 |
| Bring record banking, cached bases | 26 | 16 | 34 | 9 | 27 |
| Aeron C | 87 | 39 | 55 | 49 | 88 |
| Quill | 27 | 27 | 43 | 1 | 28 |

Emitting NOPs changes surrounding code in some reader loops. For example,
the cached reader executes 16 instructions with no pad, and 27 instructions
with nine explicit NOPs. The matched mode was calibrated by disassembling
that specialization. Its instruction target applies to this binary's steady
success path. A retry, a boundary, or a credit update changes the retired
total, and another build needs its own audit. The two fixed-padding modes
give every queue the same client work. [Executable hash and audited address ranges](fast-paths.json)

## Retired writer instructions

A separate counter run on CPUs 2 and 4 measured the original and cached
writers on the four-byte trace. Each entry is the median of eight runs.
User-space counters cover the main writer thread for process startup, warmup,
timing and teardown. The denominator includes both warmup and timed records.

| Reader padding | Original instructions/record | Cached instructions/record | Original cycles/record | Cached cycles/record |
| --- | ---: | ---: | ---: | ---: |
| 0 | 34.06 | 26.06 | 12.83 | 13.37 |
| 16 | 34.06 | 26.06 | 14.53 | 13.29 |
| Writer + 1 | 34.06 | 26.06 | 13.41 | 13.37 |

The writer retired eight fewer instructions in all three cases. With an
unpadded reader it took *more* cycles per record. With 16 NOPs it took fewer.
At writer + 1 the counter runs gave almost identical medians, 329.3 and
330.4 M/s for original and cached. The primary timing runs favored cached by
3.9% on both placements. A small throughput advantage at this balance is
sensitive to the particular run. These counters do not measure cache-line
transfers. [Writer counter runs](writer-counters-2-4.jsonl)

## Method and reproduction

Commit `4cd424c` preserves the source layout used by these commands. [Worktree instructions](../../../README.md#reproducing-earlier-experiments)

All six queues ran in one Clang 22.1.8 release binary with ThinLTO on an
x86-64 AMD Ryzen 7 6800-series host with shared 16 MiB L3 and the powersave
governor. The two record-banked layouts each used a 1 MiB byte arena, four
reclamation segments, and eight publication banks per segment. The external implementations
were Aeron 1.53.3 and Quill v13.1.0. See the [external comparison](../2026-11-20-spsc-byte-external/README.md)
for the exact dependency revisions, their memory usage and framing.

The writer filled each payload in place and published one record per call.
The timed reader summed the sequence field, then executed its configured NOPs.
Each process drained 524,288 warmup records. The four-byte trace timed
50,331,648 records. The mixed and 508-byte traces each timed 8,388,608. The
mixed trace and sequence checks match the [original byte-ring harness](../2026-11-20-spsc-byte-ring/README.md).
Each placement used 12 rounds. In each six-round cycle every policy occupied
every trial position once and immediately followed each other policy once per
workload. The two placements ran sequentially.

All 1,008 timed trials passed their checksum checks. All 84 validation runs
checked lengths, sequences, and full payloads across the warmup and 262,147
additional records.

From the repository root, point the CMake arguments below at checkouts of
the upstream releases. The runner creates new output files.

```sh
cmake --preset clang-mold-release -B /tmp/bring-cached-byte-lto \
  -DBRING_BUILD_TESTS=OFF -DBRING_BUILD_BENCHMARKS=ON -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON \
  -DBRING_AERON_SOURCE_DIR=/path/to/aeron-1.53.3 -DBRING_QUILL_SOURCE_DIR=/path/to/quill-13.1.0
cmake --build /tmp/bring-cached-byte-lto --parallel --target spsc_byte_compare
binary=/tmp/bring-cached-byte-lto/cpp/benchmarks/spsc_byte_compare
runner=cpp/benchmarks/run_spsc_byte_comparison.py
python3 "$runner" --binary "$binary" --policies single byte record cached aeron quill \
  --reader-padding 0 16 writer+1 --rounds 12 --writer-cpu 2 --reader-cpu 4 \
  --seed 20261124 --output /tmp/cached-byte-2-4.jsonl
python3 "$runner" --binary "$binary" --policies single byte record cached aeron quill \
  --reader-padding 0 16 writer+1 --rounds 12 --writer-cpu 0 --reader-cpu 10 \
  --seed 20261125 --output /tmp/cached-byte-0-10.jsonl
perf stat --no-inherit -e '{instructions:u,cycles:u}' -- "$binary" \
  --policy cached --trace small --reader-padding writer+1 --writer-cpu 2 --reader-cpu 4 \
  --warmup 524288 --items 50331648
```
