# How reader work changes byte broadcast throughput

The earlier comparison found a large Tango lead over Bring's record-banked
publisher on the mixed trace with four readers. Its large-record trials
gave every reader either zero or sixteen NOPs. Matching each reader to its own
writer reverses that result on this host. Tango retains a smaller lead over
the current record-banked implementation on fixed 508-byte records.
[Earlier measurements](../2026-11-21-spmc-byte-tango/README.md)

## Current implementations

Rates are **millions of records published per second**, through the last reader's
final delivery. Each cell gives the median of six runs on placement A followed
by the median of six runs on placement B. Multiplying by the subscriber count
gives total deliveries. All subscribers receive the indicated padding.

| Payload | Readers | Reader work | Bring two-tier | Bring record-banked | Tango AVX |
| --- | ---: | --- | ---: | ---: | ---: |
| 4 B | 1 | Zero | 311.1 / 308.7 | 300.2 / 292.5 | 201.3 / 186.0 |
| 4 B | 1 | Writer+1 | 302.9 / 296.4 | 314.2 / 304.2 | 144.7 / 130.1 |
| 4 B | 2 | Zero | 51.0 / 57.6 | 249.8 / 251.9 | 80.2 / 82.8 |
| 4 B | 2 | Writer+1 | 303.3 / 294.8 | 260.0 / 262.5 | 87.4 / 89.1 |
| 4 B | 4 | Zero | 20.7 / 22.7 | 173.5 / 178.4 | 59.6 / 60.2 |
| 4 B | 4 | Writer+1 | 280.8 / 268.2 | 197.5 / 203.1 | 53.6 / 61.9 |
| 508 B | 1 | Zero | 40.1 / 38.9 | 44.7 / 44.3 | 57.9 / 55.2 |
| 508 B | 1 | Writer+1 | 49.8 / 51.5 | 48.1 / 49.0 | 56.1 / 53.3 |
| 508 B | 2 | Zero | 20.9 / 20.5 | 24.3 / 24.3 | 41.2 / 41.2 |
| 508 B | 2 | Writer+1 | 24.7 / 23.7 | 31.5 / 32.0 | 34.7 / 34.0 |
| 508 B | 4 | Zero | 12.8 / 13.2 | 15.6 / 15.3 | 24.7 / 24.8 |
| 508 B | 4 | Writer+1 | 13.2 / 13.4 | 16.4 / 16.2 | 18.7 / 18.6 |
| Mixed | 1 | Zero | 49.3 / 47.8 | 59.1 / 58.6 | 64.9 / 65.4 |
| Mixed | 1 | Writer+1 | 68.0 / 64.3 | 79.7 / 75.0 | 66.0 / 64.0 |
| Mixed | 2 | Zero | 25.9 / 26.1 | 34.8 / 34.7 | 54.8 / 54.0 |
| Mixed | 2 | Writer+1 | 57.6 / 54.7 | 66.5 / 65.6 | 51.7 / 53.3 |
| Mixed | 4 | Zero | 15.9 / 16.4 | 21.5 / 21.6 | 45.2 / 45.8 |
| Mixed | 4 | Writer+1 | 54.3 / 54.6 | 50.6 / 47.2 | 43.5 / 44.0 |

One AMD Ryzen 7 6800H ran the writer and each subscriber on separate physical
cores. Placement A used CPUs 2/4/6/8/10, placement B used 0/10/12/14/2,
with the writer first. The smaller fan-outs used prefixes of these lists. The
machine used the powersave governor. The compiler was Clang 22.1.8 with ThinLTO,
mold, and `-O3 -march=znver3`. The native Tango adapter used the Firedancer
Zen 3 AVX publisher and reliable subscriber credits. Each queue used a 1 MiB
payload arena. Bring used four reclamation segments. Tango's descriptor depths
were 4,096 for four bytes, 1,024 for 508 bytes, and 128 for mixed sizes. These
geometries have different backlog capacities. The earlier comparison gives
their memory footprints and a separate Tango depth sweep.

The writer fills the complete payload with a four-byte sequence and a varying
suffix. Each timed reader sums the sequence. A separate full-content run
checks the order, length and bytes for every subscriber in every configuration.
All readers finish the 262,144-record warmup before timing. Tiny runs publish
16,777,216 records and the other runs publish 2,097,152. The mixed trace repeats
16 sizes from 8 to 4,092 bytes with a mean of 393.875 bytes. The 1,188 timed
trials and 198 full-content validation runs ran sequentially with balanced
timing orders after the builds finished. The archive contains individual
trials, core lists, validation results, and binary hashes. [Raw trials](matched-trials.jsonl.gz)

## How the reader instruction counts were matched

The target for one successful delivery is **that implementation's writer
instructions for the record plus one**. We measured between consecutive
iterations of the optimized loops used for timing. The counts include the
queue, copy, checksum, loop control and reader padding dispatch. Each queue has
a separate schedule. The mixed workload has a separate entry for each of its
16 phases. The two-tier writer also executes additional instructions at its
coarse publication boundary, even on a constant-size stream.

| Native policy | 4 B base NOPs | 508 B base NOPs | Mixed base NOP range | Exact held-out pairs at 4 B / 508 B / mixed (each out of 128) |
| --- | ---: | ---: | ---: | --- |
| Bring record-banked | 4 | 77 | 13–413 | 128 / 128 / 124 |
| Bring two-tier | 7 or 10 | 79 or 82 | 15–415 | 128 / 128 / 127 |
| Tango AVX | 7 | 83 | 15–419 | 126 / 126 / 127 |

For example, observed 508-byte writer/reader pairs include 117/118 instructions
for record banking and 129/130 for Tango. One matched pair can use the same
padding as another even if their absolute counts differ. The adaptive
prototype adds six instructions to each endpoint and still needs the same 77
base NOPs as ordinary record banking.

On this glibc build, copying the 504-byte suffix takes 75 or 77 retired
instructions inside the resolved copy routine depending on the relative
addresses of the source and destination. Two longer suffixes in the mixed
trace have the same two-instruction difference. The scheduled reader evaluates
the same address class and adds two NOPs on the longer path. Even an exact NOP
count depends on the instructions around it. For example, the scheduled reader
includes a lookup and an indirect jump. The zero-work timings use the ordinary
reader without that dispatcher.

The calibration runs one process with a prepublished backlog, recording both
endpoints on the same records and addresses. A Linux x86-64 helper uses hardware
breakpoints and a user-mode retired-instruction counter and checks its stop
overhead against a five-instruction loop. Eight windows establish the padding
and eight later windows verify it. The native binary hit the exact target in
1,142 of 1,152 held-out pairs. The eight-policy experimental binary hit 3,040
of 3,072. Each reported phase has an observed exact pair. Segment transitions,
credit refills and differing publication refreshes can take other paths.
Threaded trials also pay for failed polls in proportion to how closely the
reader follows the writer. Matching those retries would incorporate the
contention we want to observe into the prescribed reader work.
[Native calibration and observations](native-calibration.json) ·
[Experimental calibration and observations](experimental-calibration.json)

This sensitivity extends to the shape of the reader's work. The historical
four-byte static NOP specialization on two-tier also met its audited writer+1
target on its ordinary path and delivered 22–24 M/s at four readers. The phase
schedule follows the periodic coarse-boundary writer path, and its reader
executes a different instruction stream. Both the workload and the binary
changed between those measurements. Equal retired instruction totals do not
fix instruction latency, branch behavior, or distance between endpoints.

## What changed when readers polled a different location

In the experimental binary the ordinary Tango reader checks the sequence in the
next record's descriptor. The extra-store control also release-publishes a
record count to a bank. Its readers still poll descriptors. The bank-reader
control runs **the same extra-store writer** and checks the appropriate bank
when it exhausts its cached prefix. It then reads the existing descriptor for
the payload location and length. Both controls preserve individual publication,
layout, and credit return. Their padding schedules are calibrated separately.
[Probe sources and build instructions](probes.tar.gz)

The Bring prototype advances a local bank phase by one for encoded frames
smaller than 128 bytes and by four for larger frames. It selects one of eight
banks from that phase. Homogeneous tiny records spend eight records in a bank,
large ones spend two. Both endpoints know the length when they advance and a
joining reader can recover the phase by walking the protected published
prefix. This costs six additional instructions on each ordinary endpoint path
on this build. It adds no shared stores or metadata. Fixed two-record groups
are the simpler comparison.

Four readers, same six-policy executable and six balanced orders per placement:

| Payload | Reader work | Bring eight/group | Bring two/group | Bring adaptive | Tango | Tango + store | Tango bank reader |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 B | Zero | 167.9 / 162.1 | 35.8 / 34.7 | 205.0 / 193.8 | 59.4 / 56.2 | 49.7 / 48.5 | 18.6 / 17.8 |
| 4 B | Writer+1 | 180.4 / 182.4 | 74.7 / 69.6 | 208.4 / 201.7 | 51.4 / 55.6 | 31.3 / 31.2 | 20.3 / 19.9 |
| 508 B | Zero | 15.2 / 14.3 | 19.9 / 19.1 | 30.7 / 29.0 | 24.3 / 23.3 | 23.0 / 22.4 | 12.1 / 11.6 |
| 508 B | Writer+1 | 16.4 / 15.4 | 24.7 / 23.9 | 33.1 / 31.8 | 18.8 / 18.0 | 29.5 / 28.6 | 13.9 / 13.7 |
| Mixed | Zero | 21.2 / 20.3 | 24.8 / 24.3 | 40.6 / 41.1 | 44.2 / 42.3 | 44.0 / 41.8 | 20.5 / 20.1 |
| Mixed | Writer+1 | 46.7 / 40.7 | 58.7 / 58.3 | 62.0 / 67.6 | 43.3 / 41.3 | 42.2 / 40.9 | 32.3 / 30.7 |

With four matched readers on 508-byte records, switching from descriptor
polling to bank polling on the same extra-store writer reduced throughput from
29.5 / 28.6 to 13.9 / 13.7 M/s. On the mixed trace it went from
42.2 / 40.9 to 32.3 / 30.7 M/s. This isolates a benefit of polling
successive descriptors in that particular Tango layout. Native Tango also ran
faster after adding the extra writer store on the matched 508-byte test. The
extra-store writer takes five additional ordinary instructions, so its own
matched reader takes five more too. That comparison changes the pacing of
both endpoints.

Size-sensitive banking looks worth keeping as an experiment. At 508 bytes it
reached 33.1 / 31.8 M/s against 24.7 / 23.9 M/s for fixed two-record groups.
Both visit exactly the same sequence of banks at this size. Their different
instruction streams and endpoint pacing therefore account for part of the
gain. Fixed two-record groups did particularly well on matched mixed sizes and
particularly poorly on four-byte records. For one matched reader on placement A
the 508-byte rates were 47.5 / 54.6 / 53.5 M/s for current banking / adaptive /
Tango. For two readers they were 30.8 / 45.8 / 32.1 M/s. An application replay that
does useful payload processing would be a better basis for choosing a public
default.

The adaptive mixed result is less stable than its 508-byte result. Its six
matched four-reader trials on placement A ranged from 48.4 to 71.4 M/s
(median 62.0), compared with 64.4 to 68.6 M/s on placement B (median 67.6).

## Why Tango led with light readers

In an instrumented four-reader run, each Bring reader averaged 6.71 empty polls
per 508-byte delivery and 5.53 on the mixed trace. Tango averaged 2.19 and
2.51. A successful Bring bank refresh covered just 1.32 records at 508 bytes
and 2.16 on mixed sizes. Readers were often close enough to the writer that
the cached published prefix bought little. A writer-only PMU run on 508 bytes
recorded about 118 retired instructions and 276 cycles per record for Bring
and 130 instructions and 168 cycles for Tango, including warmup and retries.
Fewer writer instructions coexisted with more cycles. The counters did not
resolve ownership transfers on individual cache lines.

Two other controls narrow the explanation. First, on 508-byte records both
layouts already advance 512 bytes and touch eight 64-byte frame/payload lines.
Aligning Bring's inline frames to 64 bytes left its four-reader unpadded rate
at 15.7 M/s. On mixed sizes this adjustment took it from 22.5 to 23.1 M/s.
Second, a diagnostic made readers wait for a 16-record prefix on both queues.
With zero reader padding, this took Bring/Tango from 16.2/25.6 to 49.1/37.9
M/s at 508 bytes and from 23.3/45.9 to 64.5/49.5 M/s on mixed sizes. Grouping
observations changes visibility latency. These controls used fixed reader work
and help explain sensitivity to reader distance. The matched-policy comparison
above is the comparison for the writer+1 workload.
[Diagnostic trials, counters and validation](diagnostic-trials.jsonl.gz)

## Writer cycles on 508-byte records

Four subscribers consumed the sequence word. The ordinary Bring writer took
115 or 117 instructions per successful publication in the calibration probe.
Tango took 127 or 129 on the corresponding copy paths. A threaded run counting
only the writer thread showed the same difference. Values below are medians
per published record, placement A / B, rounded to the displayed precision.

| Policy | Reader work | Writer instructions | Writer cycles | M publications/s |
| --- | --- | ---: | ---: | ---: |
| Bring, eight records per bank | Zero | 117.4 / 117.4 | 275 / 275 | 15.8 / 15.2 |
| Tango | Zero | 129.3 / 129.3 | 176 / 175 | 24.9 / 23.9 |
| Bring, eight records per bank | Writer+1 | 117.4 / 117.4 | 263 / 260 | 16.6 / 16.3 |
| Tango | Writer+1 | 129.3 / 129.3 | 232 / 231 | 18.9 / 18.6 |
| Bring, two records per bank | Writer+1 | 118.2 / 118.2 | 162 / 171 | 26.5 / 24.7 |
| Bring, adaptive | Writer+1 | 123.2 / 123.2 | 129 / 131 | 34.0 / 32.0 |
| Tango extra-store writer, descriptor polling | Writer+1 | 134.9 / 134.5 | 148 / 145 | 27.4 / 29.3 |
| Same writer, bank polling | Writer+1 | 134.5 / 134.5 | 308 / 301 | 14.2 / 14.3 |

With the pinned Tango configuration, descriptors occupy 32 bytes and
`fd_mcache_line_idx` puts consecutive descriptors next to each other. The
writer moves to a new 64-byte publication line every two records. Each
descriptor supplies the sequence, payload location and length. Bring's
default writer updates one bank line eight times, while a reader at the tail
checks that bank for a new byte end. On 508-byte records the respective
publication-line intervals cover 1 KiB and 4 KiB of frame traffic. In the
unpadded diagnostic each successful Bring refresh authorized just 1.32
records on average.

Changing the reader on the same augmented Tango writer roughly doubled its
cycles per record. The writer's demand data fills from L3 or another L2
within the same CCX also rose from 0.43–0.47 to 1.51–1.53 per record.
The bank reader must discover availability and then fetch the descriptor.
These measurements implicate publication discovery and the timing of shared
accesses. They cannot assign individual cycles to a particular cache line
or distinguish an L3 fill from a transfer from another core's L2.

The 96 counter trials used the calibrated binaries, one process at a time,
six runs per configuration on each placement, in shuffled and reversed orders.
Each trial published 262,144 warmup and 8,388,608 timed records. The counter
group used `perf stat --no-inherit` on the process's main thread, which runs
the writer. User-mode counts include setup, warmup, retries and teardown,
amortized over all published records. Reader threads are excluded. Throughput
uses the timed phase through the last delivery as above. Every event ran for
100% of its enabled time. [Raw writer counters and throughput](508-writer-counters.jsonl.gz)

## Reproduce

Commit `4cd424c` preserves the source layout used by these commands. [Worktree instructions](../../../README.md#reproducing-earlier-experiments)

Build the optional Tango benchmark using the [native build instructions](../2026-11-21-spmc-byte-tango/README.md#reproduce).
From the repository root, select the executable built with those flags and
cores available on your system. The runner checks the executable hash, libc,
resolved copy implementation, publication mode, geometry and observed phase
counts. The shipped native calibration applies to the recorded binary. To
calibrate another build with user-mode PMU and child tracing enabled on Linux
x86-64, and run the same set of workloads:

```sh
bench=/tmp/bring-byte-bench/cpp/benchmarks/spmc_byte_compare
python3 cpp/benchmarks/calibrate_spmc_byte_padding.py --binary "$bench" \
    --cpus 12,14 --output "$bench.calibration.json"
python3 cpp/benchmarks/run_spmc_byte_comparison.py --binary "$bench" \
    --cpus 2,4,6,8,10 --policies record two-tier tango --output placement-a.jsonl
python3 cpp/benchmarks/run_spmc_byte_comparison.py --binary "$bench" \
    --cpus 0,10,12,14,2 --policies record two-tier tango --output placement-b.jsonl
```

The [probe archive](probes.tar.gz) contains the measured harness and byte-ring
sources. Its `native` target reconstructs the original three-policy benchmark
and its `combined` target reconstructs the experimental comparison. On the
measurement host both reproduced the executable hashes in their calibration
files. Calibrate each policy if building with a different toolchain.
The experimental four-reader runs used `--readers 4 --policies record fixed2
adapt128 tango tango-extra-store tango-bank --rounds 6` on both placements.
The additional one- and two-reader probe used `--readers 1 2 --policies record
adapt128 tango --reader-padding writer+1` on placement A.
