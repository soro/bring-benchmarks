# Evaluating two-position publication

OpenROAD layout ran concurrently with the October publication sweep. Use those
timings only as exploratory data. The archived environment records the original
source hashes, compiler and working tree. The commands below run the comparison
against the Bring revision pinned by this benchmark checkout.
[October measurements](results/2026-10-08-publication/README.md) · [Assembly findings](SPSC_PUBLICATION_ASSEMBLY.md)

The comparison uses `bring::TwoTierSpscQueue` and the eight-bank
`bring::BankedSpscQueue`. The runner calls them `dual` and `banked`. Older
assembly and measurement records refer to `bring::experimental::DualCursorSpscQueue`,
the former name for the two-tier design. Both queues use the same contiguous
payload layout, endpoint API, and reclamation scheme.

The candidate release-stores the exact position on every commit. If the commit
crosses one or more logical block boundaries, it release-stores the last completed
boundary once on a separate cache line. The reader tries the completed position
whenever its cached prefix is exhausted, including mid-block after an exact
fallback. It retains the entire acquired prefix across reclamation boundaries.
It does not round a fine-grained observation upward. Partial final blocks remain
immediately readable. Both fields are 64-byte aligned and occupy separate lines.

## Review of existing workloads

| Workload | Useful evidence | Limitation for this decision |
|---|---|---|
| C++ `spsc_codegen.cpp` | Stable entry points for individual queue paths | Standalone wrappers miss loop-level optimization and do not measure coherence. New matched banked/dual/single wrappers read one payload word. |
| C++ `spsc_probe.cpp` | Complete transfers, all-word validation, optional checked affinity, same-thread instruction profiling | All-word validation and checksumming are timed; single/batch selection is inside the operation loop. Only one publication geometry and no independent client-work controls. |
| Historical Rust `benchmark_spsc.rs` | Several implementations, same-thread controls, complete draining, dependent reader work | Varies only reader work; retries use pause/compiler barriers; validation and black boxes change endpoint costs; fixed CPUs, nonfatal affinity errors, fixed ordering, and best-run summaries. Different storage/reclamation/API implementations prevent attributing differences to publication alone. |
| Historical C++ Google Benchmark comparisons | External queue/API comparisons | Per-iteration shared stop polling, pause-based retries, ignored affinity errors, fixed CPUs, and termination without guaranteed draining. Timed writer counts need not equal consumed items. Not a suitable publication-policy experiment. |

Historical results are preserved. The new comparison is a separate executable;
changes in these harness semantics invalidate direct numeric comparisons with
those historical tables.

## Questions and staged series

The `banked` implementation has eight banks and `dual` has two positions.
The benchmark's `single` control instantiates the pinned Bring implementation
with one bank to isolate the cost of selecting a bank. It uses a private C++
type whose name and template arguments may change between Bring revisions.
Compare banked and dual at each of B=4,8,16,64 before comparing each design's best
choice. Metadata is respectively 64,512,128 bytes, excluding the common
reclamation line and endpoint-private state. Storage is always N*sizeof(T).

| Suite | Controlled changes | What it can establish |
|---|---|---|
| `serial` | One thread alternately writes/reads chunks of 1,4,8,16,64,512,8192 items | Instruction/cached-path cost at deterministic producer leads, including bank reuse periods. There is no inter-core coherence here. Per-chunk function-call and reclamation overhead is included. |
| `work` | Independent writer/reader work axes 0,2,4,8,16 plus (4,4),(16,16); 64-byte payload, N=16384 | Sensitivity to endpoint rates, caught-up operation, and full-queue pressure. Equal work counts do not mean equal endpoint speeds. |
| `payload` | 8,64,256-byte records; work (0,0),(0,8),(8,0) | Small-record payload sharing versus whole-line records and larger write traffic. Reader timing always consumes the first word only; this is not a full-payload processing comparison. |
| `capacity` | N=1024,16384 with 8,64,256-byte records | Working-set and reclamation-frequency sensitivity. Capacity changes both; this does not isolate cache footprint alone. |
| `batch` | Single-item API versus batches up to 64; work (0,0),(0,512),(512,0) per 64-item client group | Amortization and completed-boundary truncation of a dual reader's first batch. Single items copy a prepared record; batch production constructs records in place. Compare publication choices within an API. |
| `bursts` | Groups 1,4,32,256; dependent work proportional to group size, on either endpoint | Same nominal work per item clustered differently, without extra shared pacing variables. Burst phases naturally drift; no claim of a fixed queue distance. |
| `smoke` | Work (0,0),(0,8),(8,0), other settings fixed | Fast checks of the executable/runner, not final selection evidence. |

Start on distinct physical cores sharing an LLC. Repeat selected cases on another
pair, reversed writer/reader CPUs, and SMT siblings. Cross-LLC/socket experiments
require a host with that topology. Record topology rather than assuming that
neighboring CPU numbers identify separate physical cores.

A completed publication block is not necessarily a completed payload cache line:
B=4 with eight-byte records covers half a 64-byte line. Neither publication scheme
prevents payload sharing when endpoints approach each other. Eight banks can
isolate metadata when reader/writer blocks map to different banks; the completed
cursor instead shares one line that is updated less often. Throughput alone does
not identify which line caused a stall.

## Harness rules

- Explicit affinity is required and failures abort. Single-thread mode needs only
  a writer CPU; threaded mode rejects assigning both endpoints to one logical CPU.
- Create the queue/consumer thread before warmup. Transfer at least four ring
  traversals in the runner, drain them, then synchronize before timing. This
  touches the whole payload; it is a warm steady-state experiment, not cold-start
  latency. Warmup ends empty, so subsequent backlog is natural rather than fixed.
- Time from the shared start barrier to the later endpoint finish. Allocation,
  thread creation, affinity, warmup, and joining are excluded. Include the last
  client-work group and drain every measured item.
- Plain retry loops: no pause, yield, sleeps, timers, shared stop/progress flags,
  or occupancy feedback inside transfer loops. Client work is dependent integer
  arithmetic, applied once per successful group, never once per retry. Zero-work
  and single/batch paths are selected before entering the loops.
- Initialize every payload word. The primary reader accumulates its sequence word
  into a local checksum, checked after timing; an aggregate checksum is only a
  basic guard, not order validation. Full sequence/all-word validation and retry
  counting are compiled into `spsc_compare_diagnostics` instead. Its timing is
  diagnostic, never pooled with primary timings. Even local counters/validation
  can shift the rate balance. No occupancy or coarse-hit instrumentation is
  claimed by these retry counts.
- Inspect the actual benchmark loops as well as wrappers. In an initial harness
  draft, a returned result structure made Clang update the checksum in memory on
  every item. The final loops use local scalar accumulators and copy results out
  afterward. That draft's measurements are excluded from the recorded evaluation.
- Shuffle workload groups and candidate order each round with a recorded seed.
  Retain all raw trials; report medians, spread, and matched-round dual/banked
  ratios, never just the winning sample. Ratio <1 favors dual. Save source and
  binary hashes, build cache, compiler, CPU topology/governor, and exact commands.
- Use short runs only to screen the matrix. The runner flags intervals below
  100 ms; repeat promising/regressing cases with enough items for >=100–250 ms
  each, five or more repetitions, and another core assignment. Inspect raw
  distributions if results are bimodal. Do not declare a universal winner from
  a narrow minimum or a large-work case dominated by client arithmetic.
- Record known background activity with `--notes`. Quiet, repeatable conditions
  are a prerequisite for drawing timing conclusions. Pinning threads does not
  isolate LLC, memory bandwidth, package power, or SMT-sibling activity.

## Running

From the root of `bring-bench`, build the comparison and its assembly probes.

```sh
git submodule update --init deps/bring
cmake --preset clang-mold-release -DBUILD_TESTING=OFF
cmake --build --preset clang-mold-release --parallel --target spsc_compare spsc_compare_diagnostics spsc_codegen

# Run the SPSC implementation tests from the same Bring revision.
cmake -S deps/bring/cpp -B build/bring-tests -DBRING_BUILD_TESTS=ON -DCMAKE_BUILD_TYPE=Release
cmake --build build/bring-tests --parallel --target test_spsc_queue
ctest --test-dir build/bring-tests -R '^test_spsc_queue$' --output-on-failure

# CPU numbers are examples: inspect topology/allowed affinity first.
python3 cpp/queues/spsc/run_spsc_comparison.py --suite work \
  --items 20000000 --repetitions 5 --writer-cpu 2 --reader-cpu 4 \
  --output /tmp/spsc-work

# Separate correctness and retry diagnostics, including partial final batches.
./build/clang-mold-release/cpp/spsc_compare_diagnostics \
  --implementation dual --block 64 --payload 256 --batch 64 --burst 64 \
  --items 1000003 --writer-cpu 2 --reader-cpu 4
```

The runner supports `--suite all` for the complete matrix, `--blocks 4 8` for a
focused comparison, `--work-pairs 0:0 0:1 0:2` with `--suite work` for
a finer sweep around a rate transition, and `--binary`/`--compiler` for another toolchain or the
separate diagnostic binary. It refuses to overwrite an existing result directory.
Every raw JSON line contains its command and round; CSV summaries retain spread.
Do not run benchmarks concurrently with one another or with compilation.

## Instructions, cycles, and coherence attribution

Compile `cpp/queues/spsc/spsc_codegen.cpp` at `-O3 -DNDEBUG`, both GCC and Clang,
with `-DBRING_SPSC_BLOCK_SIZE=4` (and 8,16,64) for assembly inspection. Use the
same architecture flags across implementations. Count paths separately: ordinary
write, publication boundary, reader cached hit, completed-cursor hit, exact
fallback, empty, and reclamation. Static instructions are not micro-ops or cycles.

```sh
perf stat -e cycles,instructions,branches,branch-misses,context-switches,cpu-migrations -- \
  ./build/clang-mold-release/cpp/spsc_compare --mode serial \
  --implementation dual --block 4 --burst 64 --items 50000000 --writer-cpu 2
```

External `perf stat` includes startup/warmup as well as transfer; use long runs
and describe that scope. Threaded counts include failed attempts on both endpoints,
so instructions/item is not solely the successful operation's cost. Avoid event
multiplexing or record its running percentage. Generic cache-miss counts do not
measure ownership transfers and cannot establish the coherence hypothesis.

Use sampled line attribution only on hardware with trustworthy support. The
[perf c2c manual](https://man7.org/linux/man-pages/man1/perf-c2c.1.html) states that
AMD sampling uses IBS and that Zen3 CPUs do not support this c2c analysis. Exposed
IBS events alone are not evidence that this host can reliably attribute HITM.
The [perf stat manual](https://man7.org/linux/man-pages/man1/perf-stat.1.html)
documents event scope and multiplexing. Until line attribution is available,
report throughput and instruction evidence separately from the coherence model.

Follow-up latency measurements should be a separate sparse timestamp experiment
with a specified offered load; stamping every item would change this experiment.
Likewise, do not enforce queue distance using another shared counter: that would
introduce the coherence traffic being studied. These experiments evaluate the
natural operating regimes, not prescribed reader/writer separation.

A separate many-queue/competing-working-set experiment is needed to quantify the
aggregate cache cost of 512 versus 128 bytes of publication metadata. The present
single-queue capacity sweep does not establish that eight banks stay cheap when
an application keeps many queues active.
