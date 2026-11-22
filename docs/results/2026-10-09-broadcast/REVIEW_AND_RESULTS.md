# Broadcast validation, timings, and proposed cleanup — 2026-10-09

No implementation or harness source was edited after the user requested approval
before further changes. Source hashes were checked against `environment.json`
after the runs. This directory contains measurement artifacts, not an approved
follow-up patch.

## Validation

- Current harness and SPMC queue suites passed in both Clang debug and release.
- All 10 harness tests passed with GCC release and Clang ASan/UBSan
  (`detect_leaks=0`).
- All requested broadcast executables and validation companions compiled. The
  build warns about two uses of deprecated `benchmark::internal::Benchmark`.
  The GCC harness test also warns about a signed/unsigned comparison at the
  assertion of reader-vector size. These have not been fixed.
- The private-name/comment cleanup in `spmc_queue.hpp` produced byte-for-byte
  identical Clang `-O3 -DNDEBUG` assembly for `spmc_codegen.cpp` before and after.
- All five implementations passed the full-payload validation sweep at 65,539
  messages (two repetitions) and 1,048,579 messages (one repetition). These counts
  exercise wraparound and a partial final segment.
- **The historical byte buffer subsequently failed longer timing sweeps**, with
  payload/count failures and drain timeouts. Its third timing output is incomplete.
  All byte-buffer timings are excluded from comparisons, including passing rows.
  Passing a short validation does not establish correctness of this implementation.

ThreadSanitizer reported a race on the startup deadline, between the write before
`start.count_down()` and a read after `start.wait()`. A queue-free latch program
reproduced the warning; explicitly rechecking `try_wait()` after waiting eliminated
it in the reproduction. The installed libstdc++ 16 wait implementation can return
a value loaded inside the shared library without another instrumented header-side
load. This is evidence of a sanitizer visibility problem, not a clean TSan result
for the harness. The original report and minimal reproduction are retained here.
No workaround or suppression was added to the repository source. The relevant
library path is visible in the [GCC 16 atomic-wait source](https://gcc.gnu.org/onlinedocs/gcc-16.1.0/libstdc%2B%2B/api/a00719_source.html).

## Method

Ryzen 7 6800-family environment: the topology listing maps sixteen logical CPUs
to eight cores, with shared 16 MiB L3 and 512 KiB L2 per core. The `lscpu` summary
reports both 6800H and 6800U model names; retain that environment ambiguity when
interpreting the results. Clang release, `-O3 -DNDEBUG`, no architecture-specific tuning
or LTO. Full environment and source hashes are in `environment.json`.

Writer CPU 0; reader CPUs 2, 4, 6, 8, 10, 12, 14, then 3. The eight-reader case
therefore adds an SMT sibling and is not part of the physical-core scaling sweep.
No affinity, governor, frequency, or system service configuration was changed.
CPU scaling was enabled. Treat these as exploratory workstation measurements.

Primary timing: 1,048,576 messages per round; 0.1 second Google Benchmark minimum
per repetition; three repetitions per executable invocation; three sweeps with
shuffled executable order and randomized interleaving of repetitions. Each retained
configuration has nine raw repetition samples. The failing byte buffer was removed
when completing the third sweep. Timings include delivery to every reader.

Follow-up: 16,777,216 messages in one round per repetition, seven repetitions,
for the one-reader cases and two-reader SPMC controls. The follow-up was motivated
by the large one-reader variance, not used to replace inconvenient primary samples.
Raw logs, JSON, commands, and per-case samples are retained.

## Primary results

Median **million completed producer publications per second**. A publication
is delivered to every reader; do not multiply throughput by reader count when
comparing producer rates. `Historical 1/2` are the two fixed-entry experiments,
now both configured with 16K entries, four segments, and publication block eight.

| Readers | SPMC 16K/2 | SPMC 16K/4 | SPMC 16K/8 | SPMC 32K/2 | Historical 1 | Historical 2 | Disruptor |
|---:|---:|---:|---:|---:|---:|---:|---:|
| 1 | 71.86 | 75.74 | 68.76 | 74.44 | 39.56 | 61.21 | 334.38 |
| 2 | 39.50 | 36.43 | 38.37 | 40.26 | 25.08 | 22.68 | 42.73 |
| 4 | 25.84 | 25.26 | 25.52 | 26.84 | 14.33 | 16.10 | 25.18 |
| 7 | 16.88 | 18.73 | 17.88 | 17.46 | 10.29 | 11.33 | 15.04 |
| 8 | 16.31 | 17.28 | 17.34 | 17.30 | 10.13 | 11.70 | 14.40 |

One-reader primary results are particularly variable: SPMC 16K/two segments spans
56.53–422.03 M/s. A single best sample would give a misleading picture.

## Longer-round follow-up

Same unit: million completed producer publications per second. Range is minimum
to maximum of seven raw samples, not a confidence interval.

| Configuration | Median | Range |
|---|---:|---:|
| `BM_Disruptor_MultiReader/readers:1` | 353.55 | 346.14–359.28 |
| `BM_Optimized2_MultiReader/readers:1` | 50.05 | 48.55–63.22 |
| `BM_Optimized_MultiReader/readers:1` | 46.91 | 45.41–47.90 |
| `BM_Spmc_MultiReader/readers:1/capacity:16384/segments:2` | 73.96 | 73.22–99.98 |
| `BM_Spmc_MultiReader/readers:1/capacity:16384/segments:4` | 66.56 | 66.04–67.15 |
| `BM_Spmc_MultiReader/readers:1/capacity:16384/segments:8` | 77.40 | 74.55–79.46 |
| `BM_Spmc_MultiReader/readers:1/capacity:32768/segments:2` | 73.21 | 67.88–74.23 |
| `BM_Spmc_MultiReader/readers:2/capacity:16384/segments:2` | 39.98 | 39.86–40.18 |
| `BM_Spmc_MultiReader/readers:2/capacity:16384/segments:4` | 38.66 | 38.51–38.77 |
| `BM_Spmc_MultiReader/readers:2/capacity:16384/segments:8` | 37.18 | 25.69–38.11 |
| `BM_Spmc_MultiReader/readers:2/capacity:32768/segments:2` | 40.87 | 40.41–41.01 |

## Interpretation

Two segments remain a reasonable low-overhead option, but these measurements do
not establish them as the fastest general default. At fixed 16K capacity they
lead four segments with two readers, are close with four readers, and trail four
segments with seven readers. The larger two-segment ring gives modest gains in
some cases, rather than a decisive general improvement.

The long-round one-reader results also change the ordering between segment
counts. Startup and producer/consumer phase are plausible contributors; the
measurements do not isolate them. Disruptor's one-reader result is substantially
better here, and its cached-availability batch reclamation differs materially
from the segment-pin queues. The gap should not be attributed to reader RMWs
without a controlled experiment.

At seven readers, SPMC 16K/two segments sustains about 16.9 M publications/s. Its
steady-state handoff formula implies only about 29,000 reader RMWs/s, versus
118 M deliveries/s. Those RMWs may arrive in bursts, but there is no clear
counter-contention crossover in this sweep. Payload distribution, publication
polling, headroom, and reader phase remain confounded. More phase/client-work
controls would be a separate benchmark extension requiring approval.

## Code changes already present before the approval boundary

These are listed for review, not claimed to be newly approved:

- Extracted the producer and consumer loops from the harness's thread/timing
  orchestration into `produce()` and `consume()`.
- Used `std::jthread` to join workers on unwinding; thread-launch failure still
  explicitly cancels and releases the start latch before destruction.
- Preserved endpoint failures as `std::exception_ptr`, including non-standard
  exceptions. A distinct cancellation signal prevents a peer's cancellation from
  masking the original error. Failures are inspected before incomplete counts.
- Added a final catch in the Google Benchmark wrapper for non-standard adapter
  exceptions, and corrected the byte-buffer adapter's direct include dependency.
- Renamed SPMC private identifiers: `exact` → `published_tail`, `completed` →
  `published_block_end`, `closed` → `closed_bit`, `writable/readable` →
  `prepare_write/prepare_read`, `acquire` → `refresh_publication`, `transfer` →
  `transfer_pin`, `distance` → `forward_distance`, `available` →
  `has_published_items`, and the pointer-returning `values()` → `slot()`.
  Added comments distinguishing acquired publication end from readable segment
  end. Queue memory ordering and algorithm were not changed.

## Exact proposed next changes — awaiting approval

1. **Remove build warnings in our code.** Replace the two deprecated
   `benchmark::internal::Benchmark` declarations with `benchmark::Benchmark` for
   the configured dependency. Use an unsigned expected size in the harness test.
   This is an API/type cleanup only.
2. **Make supported SPMC geometries explicit.** Replace the runtime capacity/
   segment if-chain and its implicit final eight-segment fallback with four
   template benchmark registrations: 16K/2, 16K/4, 16K/8, and 32K/2, each using
   the same reader-count arguments. The generated benchmark names would reflect
   the template geometry. This removes duplicated dispatch/registration knowledge
   without adding a dispatch framework.
3. **Improve validation errors and their tests.** In validation builds, retain the
   first wrong message/word and its expected/actual values, then report them after
   joining. Add focused checks that a reader's original exception, including a
   non-standard exception, survives cancellation. Keep those diagnostics out of
   the ordinary timed payload loop.

No change to queue memory ordering, segment defaults, registration protocol,
lifetime management, payload layout, or retry policy is proposed in this cleanup.
The latch/TSan issue should remain documented unless a workaround is separately
approved. The historical byte buffer needs a separate correctness investigation.
