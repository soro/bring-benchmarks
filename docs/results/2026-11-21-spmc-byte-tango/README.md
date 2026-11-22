# Reliable byte broadcast with Bring and Firedancer Tango

The larger-record results here used fixed reader work. The
[follow-up comparison](../2026-11-21-spmc-byte-large-records/README.md)
matches each reader's successful iteration to its own writer plus one retired
instruction for all three payload traces.

With four unpadded readers, record banking delivered **160–166 million four-byte
publications/s** across the two CPU placements. Two-tier delivered 20–22 million
and Tango's Zen 3 publisher delivered 60–62 million. For four readers on the
mixed trace, Tango delivered 46–47 million against 23 million for record
banking. Tango also led on 508-byte records. Its scalar publisher sustained
27.9 million/s with four unpadded readers on that trace.

The banked Bring reader does one extra instruction on its ordinary cached
four-byte path. Where readers poll for the next record is a more plausible
explanation for the fan-out difference than that one instruction. In two-tier
mode a caught-up reader can touch the same fine line on every miss. Banking
gives readers separated by a few groups different lines to poll and lets a
lagging reader consume an entire acquired prefix. Verifying this explanation
would require measuring coherence events.

## What each reader did

All subscribers joined before warmup. Each writer published one fragment per
record and filled every byte. A timed reader read and summed the first four
bytes and executed the selected client padding. A separate validation process
checked every record's sequence, length and remaining payload bytes on every
reader. The mixed trace repeats 16 sizes from 8 to 4,092 bytes with a mean
payload of 393.875 bytes. These workloads cover header-oriented consumption.
Processing every payload byte in an application would change the balance.
[Shared client code](../../../cpp/buffers/byte_workload.hpp)

The test pinned one endpoint per physical core on a Ryzen 7 6800-series
machine with a shared 16 MiB L3 and the `powersave` governor. The writer ran
on CPU 2 with readers on 4/6/8/10, then on CPU 0 with readers on 10/12/14/2.
The 1- and 2-reader cases use prefixes of those lists. After 262,144 warmup
records were consumed by all readers, the clock ran through the final delivery.
Tiny trials published 16,777,216 records, larger trials 2,097,152. Each
three-policy workload used all six trial orders. Samples ran sequentially.
The JSONL files include validations, round numbers, binary hashes and geometry.
The `ns_per_item` field gives reciprocal throughput.

## Throughput by fan-out

Cells give median millions of **publications** per second on the first / second
CPU placement. Each publication goes to every reader. Multiply by the reader
count for total deliveries. Each median uses six measurements. “One” pads
only the first subscriber. “All” pads every subscriber.

| Payload | Readers | Reader NOPs | Two-tier | Record-banked | Tango AVX |
| --- | ---: | --- | ---: | ---: | ---: |
| 4 B | 1 | 0 | 299.9 / 278.5 | 305.2 / 292.0 | 192.8 / 173.5 |
| 4 B | 1 | 16, all | 346.2 / 321.5 | 282.3 / 274.2 | 129.3 / 125.2 |
| 4 B | 2 | 0 | 43.4 / 45.9 | 246.9 / 229.2 | 84.2 / 86.4 |
| 4 B | 2 | 16, all | 257.8 / 259.8 | 249.1 / 244.4 | 89.7 / 91.2 |
| 4 B | 2 | 16, one | 56.0 / 57.8 | 255.2 / 254.0 | 67.8 / 69.3 |
| 4 B | 4 | 0 | 20.2 / 22.4 | 160.1 / 166.0 | 60.3 / 61.5 |
| 4 B | 4 | 16, all | 22.7 / 24.6 | 202.4 / 200.3 | 59.8 / 68.2 |
| 4 B | 4 | 16, one | 20.6 / 22.9 | 164.1 / 171.0 | 44.9 / 48.7 |
| Mixed | 1 | 0 | 43.7 / 44.0 | 55.3 / 54.5 | 68.8 / 65.5 |
| Mixed | 1 | 16, all | 50.8 / 49.7 | 61.6 / 59.6 | 56.2 / 54.4 |
| Mixed | 2 | 0 | 25.4 / 25.7 | 34.9 / 34.4 | 54.8 / 54.6 |
| Mixed | 2 | 16, all | 27.5 / 27.5 | 36.6 / 36.3 | 39.7 / 41.1 |
| Mixed | 2 | 16, one | 26.4 / 26.4 | 35.9 / 35.5 | 45.2 / 43.9 |
| Mixed | 4 | 0 | 16.0 / 16.6 | 22.7 / 22.8 | 46.5 / 46.7 |
| Mixed | 4 | 16, all | 16.1 / 16.8 | 22.7 / 22.9 | 29.5 / 29.3 |
| Mixed | 4 | 16, one | 16.0 / 16.6 | 22.4 / 22.7 | 38.2 / 36.9 |
| 508 B | 1 | 0 | 39.2 / 38.3 | 41.0 / 40.8 | 55.3 / 52.4 |
| 508 B | 1 | 16, all | 43.3 / 42.6 | 45.5 / 46.3 | 37.2 / 36.4 |
| 508 B | 2 | 0 | 21.0 / 20.6 | 23.6 / 23.4 | 40.0 / 38.9 |
| 508 B | 2 | 16, all | 21.7 / 21.3 | 25.0 / 25.0 | 25.2 / 25.1 |
| 508 B | 2 | 16, one | 21.3 / 20.9 | 24.4 / 24.5 | 27.8 / 27.8 |
| 508 B | 4 | 0 | 13.1 / 13.5 | 15.8 / 15.4 | 24.9 / 24.9 |
| 508 B | 4 | 16, all | 13.1 / 13.5 | 15.5 / 15.2 | 17.9 / 17.9 |
| 508 B | 4 | 16, one | 13.0 / 13.4 | 15.6 / 15.3 | 20.0 / 20.0 |

[First placement, raw trials](primary.jsonl) · [Second placement, raw trials](alternate.jsonl)

## Calibrating the tiny-record reader

These static counts are from the successful four-byte loops in the timed
executable. They include the payload, checksum and client loop. A Bring reader
has a cached published end. The Tango writer has credit and the reader sees
its expected descriptor. Every eighth two-tier publication takes 36
instructions. Refreshing a Bring reader takes 30–32 instructions on the
successful paths audited here. Actual retries and rollovers add work.

| Queue | Writer | Reader, no pad | Reader, 16 NOPs | NOPs for writer + 1 | Matched reader |
| --- | ---: | ---: | ---: | ---: | ---: |
| Two-tier | 33 | 20 | 39 | 11 | 34 |
| Record-banked | 31 | 21 | 36 | 12 | 32 |
| Tango AVX | 38 | 25 | 42 | 13 | 39 |

Each reader gets the calibrated padding below. Code generation around the NOP
sequence changes between specializations. Re-audit the final executable when
changing the compiler, flags or benchmark. [Address ranges and binary hash](fast-paths.json)

| Readers | Two-tier | Record-banked | Tango AVX |
| ---: | ---: | ---: | ---: |
| 1 | 337.5 / 310.5 | 419.6 / 402.0 | 125.9 / 124.0 |
| 2 | 248.7 / 244.8 | 264.5 / 263.4 | 84.0 / 87.7 |
| 4 | 21.9 / 23.9 | 202.4 / 211.1 | 49.1 / 53.5 |

[Matched first placement](matched-primary.jsonl) · [Matched second placement](matched-alternate.jsonl)

The calibrated reader raised two-tier's tiny-record throughput to 245–249
million/s with two readers. At four readers it reached only 22–24 million/s.
Banking reached 202–211 million/s in that same four-reader test. Endpoint
instruction counts alone cannot explain the change with subscriber count.

## Tango publisher and credit window

Firedancer's Zen 3 build selects an aligned 256-bit descriptor store. The
native AVX function explicitly assumes that store is atomic on the target.
The comparison also ran the upstream scalar sequence-based publisher, the
adapter's default. Both use native mcache descriptors, compact dcache payloads,
fctl flow control and one fseq per reader. The reader probes the sequence
once and borrows the payload until its callback returns. The producer consults
the readers when cached credits run out. A reader returns credits every
`clamp(depth / 8, 1, 64)` records and flushes outstanding credits on an empty
poll. The full tile scheduler is outside the timed path.
[Native publication functions](https://github.com/firedancer-io/firedancer/blob/ccf8664261dc8091bc9b97ab1e7a64f91c87d6e2/src/tango/mcache/fd_mcache.h) ·
[Firedancer Zen 3 configuration](https://github.com/firedancer-io/firedancer/blob/ccf8664261dc8091bc9b97ab1e7a64f91c87d6e2/config/machine/linux_clang_zen3.mk)

The first placement used a 1 MiB data arena for all three queues. The Bring
state adds 832 bytes of control for two-tier or 2,624 for banking on this
target. The table gives Tango's formatted object footprints with four readers,
excluding local handles and allocator bookkeeping on both sides. Bring backlog
is the number of records accepted from an empty ring with an initial subscriber
held at frame zero, computed by packing the actual trace into four segments.
Tango reserves compact wrap space at the trace's maximum payload size and
uses a power-of-two descriptor count. Equal arena bytes yield quite different
numbers of outstanding records.

| Trace | Bring backlog, records | Tango descriptor depth | Tango total bytes |
| --- | ---: | ---: | ---: |
| 4 B | 131,072 | 4,096 | 1,184,648 |
| Mixed | 2,631 | 128 | 1,057,672 |
| 508 B | 2,048 | 1,024 | 1,086,344 |

The last column below increases Tango's mixed-trace depth from 128 to 2,048,
closer to Bring's 2,631-record headroom. That changes its data arena from
1,048,576 to 8,396,800 bytes and its four-reader total to 8,467,336 bytes.
The scalar and larger-depth checks ran separately on the first placement.
Values are medians in millions of publications per second.

| Trace | Readers | NOPs per reader | Tango scalar | Tango AVX | Tango AVX, depth 2,048 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 B | 1 | 0 | 130.4 | 192.8 | — |
| 4 B | 1 | 16 | 89.2 | 129.3 | — |
| 4 B | 2 | 0 | 79.2 | 84.2 | — |
| 4 B | 2 | 16 | 58.0 | 89.7 | — |
| 4 B | 4 | 0 | 57.9 | 60.3 | — |
| 4 B | 4 | 16 | 37.9 | 59.8 | — |
| Mixed | 1 | 0 | 65.1 | 68.8 | 79.3 |
| Mixed | 1 | 16 | 53.3 | 56.2 | 71.6 |
| Mixed | 2 | 0 | 54.5 | 54.8 | 61.3 |
| Mixed | 2 | 16 | 38.9 | 39.7 | 46.4 |
| Mixed | 4 | 0 | 45.7 | 46.5 | 56.8 |
| Mixed | 4 | 16 | 29.5 | 29.5 | 32.4 |
| 508 B | 1 | 0 | 59.1 | 55.3 | — |
| 508 B | 1 | 16 | 37.1 | 37.2 | — |
| 508 B | 2 | 0 | 42.8 | 40.0 | — |
| 508 B | 2 | 16 | 25.5 | 25.2 | — |
| 508 B | 4 | 0 | 27.9 | 24.9 | — |
| 508 B | 4 | 16 | 17.8 | 17.9 | — |

[Scalar Tango trials](scalar.jsonl) · [Larger mixed-trace window](deep-mixed.jsonl)

## Reproduce

Commit `4cd424c` preserves the source layout used by these commands. [Worktree instructions](../../../README.md#reproducing-earlier-experiments)

The optional comparison builds the unmodified native Tango sources from
Firedancer v26.10.8. The AVX experiment here uses the same target as the
upstream Zen 3 profile. Leave `BRING_TANGO_ATOMIC_AVX` off for the scalar
sequence-based publisher. The Bring-only build needs no Firedancer checkout.
[Pinned Firedancer source](https://github.com/firedancer-io/firedancer/tree/ccf8664261dc8091bc9b97ab1e7a64f91c87d6e2/src/tango)

```sh
git clone --depth 1 --branch v26.10.8 https://github.com/firedancer-io/firedancer.git /tmp/bring-firedancer
cmake --preset clang-mold-release -B /tmp/bring-byte-bench \
  -DBRING_BUILD_BENCHMARKS=ON -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON \
  -DCMAKE_C_FLAGS=-march=znver3 -DCMAKE_CXX_FLAGS=-march=znver3 \
  -DBRING_FIREDANCER_SOURCE_DIR=/tmp/bring-firedancer -DBRING_TANGO_ATOMIC_AVX=ON
cmake --build /tmp/bring-byte-bench --parallel --target spmc_byte_compare
bench=/tmp/bring-byte-bench/cpp/benchmarks/spmc_byte_compare
python3 cpp/benchmarks/run_spmc_byte_comparison.py --binary "$bench" \
  --cpus 2,4,6,8,10 --reader-padding 0 16 --one-padded --seed 20261121 --output primary.jsonl
```

The alternate placement used seed 20261122. The matched four-byte runs used the
static padding specializations in the [archived instruction audit](fast-paths.json)
and seeds 20261125 and 20261126. The current executable uses calibrated
phase schedules. Its instructions and measurements are in the follow-up comparison.
The scalar check used `--policies tango --reader-padding 0 16 --no-one-padded --seed 20261123` with its own build.
The larger-window check used `--policies tango --traces mixed --tango-depth 2048
--reader-padding 0 16 --no-one-padded --seed 20261124` with the AVX build. The runner requires a
fresh output filename for each invocation.
