# Broadcast comparison harness

The broadcast executables use one runner in
`cpp/comparisons/broadcast_harness.hpp`. Bring SPMC, optional Disruptor, and the optional
single-reader Folly and PEX BBQ adapters all use the payload, drain checks,
placement, and timing described here.

## Workload and timing

Each Google Benchmark iteration is one complete round, with a fresh queue and a
fixed message count (default 1,048,576). The writer publishes sequences starting
at zero. Every 64-byte payload contains eight initialized words: sequence through
sequence + 7. By default each reader sums all eight words. Every reader must
drain the configured number of messages and produce the sum expected for its
selected workload. An error invalidates the row.

All subscriptions and thread creation happen before timing starts. Queue
allocation and initialization occur with the writer pinned. Readers report ready
after successfully setting their affinity; a start latch releases them for the
round. Manual elapsed time runs from immediately before that release through the
latest producer/reader completion timestamp. It includes release/wakeup overhead,
payload preparation, payload consumption, retries, and the final drain. It
excludes registration, thread creation, joining, result checks, and destruction.
There is no separate warmup inside a round: increase the message count to check
sensitivity to startup/cold-cache effects before drawing steady-state conclusions.

The displayed **Time is per round**, not per message. Use:

- `items_per_second`: completed producer publications per second.
- `bytes_per_second`: producer publications times 64 bytes per second.
- `deliveries/s`: aggregate completed reader deliveries per second; this counts
  one broadcast message once per reader and is not a memory-bandwidth counter.
- `ReadPerWrite`: must equal the number of readers (zero for write-only cases).

Writer-only cases use the same initialized payloads and count successful
publications. They never reset a full queue and count that reset as a write.
They do not exercise payload consumption or inter-core handoffs.

Readers terminate by their local message count, not a shared stop flag or sentinel.
Per-thread checksums and counters are accumulated locally and reported after the
loop. Mutable reader endpoints and result records occupy separate 64-byte cache
lines, including adapters whose native cursor objects are smaller. The harness adds no pause or yield to queue retries. Every 1,024 failed
attempts, an endpoint checks cancellation and a deadline (30 seconds from release
by default); this watchdog adds work to unsuccessful calls only. An exception or
timeout cancels peers and joins the threads before reporting an error. The deadline
is checked on retries, not successful operations, so it is not a hard execution
limit. An external process timeout also covers queue operations that retry internally.

## Placement

Set `BRING_BENCH_CPUS` to distinct logical CPU IDs: writer first, then readers.
The runner takes the prefix required by each case and records it in the result
label. It checks the calling thread's allowed affinity mask, checks each pinning
operation, and restores the caller's original mask after every round. An absent,
invalid, disallowed, or too-short list rejects the case instead of silently
running elsewhere. Explicit affinity currently requires Linux.

Choose physical cores deliberately. Reader counts are explicitly 1, 2, 4, 7, and
8; there is no assumption that even-numbered CPUs represent different cores.
On an eight-core machine, one writer plus eight readers necessarily includes SMT
sharing or oversubscription. Keep that case separate from the physical-core sweep.
The harness records logical IDs; it does not infer topology or classify SMT.

## Validation and execution

Each typed comparison executable has a companion with suffix `_validate`. Its validation build
additionally checks the sequence and every payload word on every delivery, and
reports writer retries per publication and reader retries per delivery. These
checks and counters are compiled out of the normal build. The normal checksum
ensures payload use and catches many failures, but is not an ordering proof:
permutations and checksum collisions can pass it. Validate each selected
implementation/configuration before collecting performance results, and do not
compare validation-build throughput against normal-build throughput.

`test_broadcast_harness` exercises complete draining, payload corruption,
checksum-preserving reordering, a missing final message, endpoint/registration
exceptions, writer-only accounting, affinity restoration, and the actual SPMC
adapter across wraparound and a partial final segment. It needs three allowed
logical CPUs for its threaded cases and skips those cases otherwise. It does not
require Google Benchmark.

From the root of `bring-bench`, initialize the library and Google Benchmark,
then build the timed and validation executables. For a Disruptor comparison,
also initialize `contrib/disruptor4cpp` before configuring. Choose CPU IDs
from the measurement machine's allowed affinity mask.

```sh
git submodule update --init deps/bring contrib/benchmark
cmake --preset clang-mold-release -DBRING_BUILD_COMPARISONS=ON -DBUILD_TESTING=OFF
cmake --build --preset clang-mold-release --parallel --target benchmark_spmc_queue benchmark_spmc_queue_validate

# Short correctness exercise: one round, several wraps, partial final segment.
BRING_BENCH_CPUS=0,2 BRING_BENCH_MESSAGES=65539 \
  timeout 15s ./build/clang-mold-release/cpp/comparisons/benchmark_spmc_queue_validate \
  --benchmark_filter='BM_Spmc_MultiReader/readers:1/capacity:16384/segments:2/' \
  --benchmark_min_time=1x

# Later, on an otherwise idle machine, matched-capacity physical-core sweep.
BRING_BENCH_CPUS=0,2,4,6,8,10,12,14 \
  ./build/clang-mold-release/cpp/comparisons/benchmark_spmc_queue \
  --benchmark_filter='BM_Spmc_MultiReader/readers:(1|2|4|7)/capacity:16384/' \
  --benchmark_min_time=1s --benchmark_repetitions=5 \
  --benchmark_out=broadcast.json --benchmark_out_format=json
```

`BRING_BENCH_MESSAGES` changes messages per round, and
`BRING_BENCH_TIMEOUT_MS` changes the retry deadline. Both accept integers in
1..1,000,000,000. Labels record message count, placement, reader work, validation,
and padding mode. Google Benchmark controls rounds and repetitions. Inspect
`error_occurred` in JSON output before using a row, including when the process
exits successfully.

## Reader work and instruction padding

Set `BRING_BENCH_READER_WORK=minimal` to sum just the sequence word or
`checksum` to sum the entire payload (default). Both modes use the final sum
to keep the reads observable. Only the validation executable checks every word
against its expected value on every delivery.

Use `BRING_BENCH_READER_PADDING` to choose the work after each delivery.

| Value | Work after a successful delivery |
|---|---|
| `0` (default) | Ordinary reader loop, no padding dispatch. |
| `1`–`1024` | Every reader executes the specified number of NOPs and the jump into the NOP sequence. A fixed NOP count is a workload control. |
| `writer+1` | In the timed executable, calibrate each reader for the selected adapter, queue geometry, reader work, fan-out, and CPU placement. |

For example, run the same multi-reader case with `minimal` and
`BRING_BENCH_READER_PADDING=0`, then with `writer+1`. Each executable
selects its own padding. The writer-only rows have no reader work to match.

Typed `writer+1` targets **mean user-mode retired instructions per successful
loop iteration**. Before timing, the running binary opens a Linux hardware
counter on each selected worker CPU in turn. A lap publishes one record per
physical ring slot. The calibration uses one queue for all 27 laps. It warms
up for two laps so every slot has been both filled and reused. It then measures
five laps with the bare reader and five with the zero-NOP dispatch path to
select a whole number of NOPs for each reader. Three fresh five-lap windows
verify the selection. Each must put every reader within 0.25 instructions of
that window's writer mean plus one.

Within each window, the producer fills a bounded burst and every subscriber
drains it before the next fill. The three verification windows use different
burst lengths to vary where those fills end relative to queue boundaries. Each
worker calls the same compiled loop used for timing. Its mean is the sum of
retired instructions across bursts divided by the number of records in the
window. A retry, missing counter, unreachable target, or failed verification
marks the case as an error. Explicit numeric padding runs without hardware
counters.

The JSON counters include the ring size, warmup writes, writes per window and
verification window count, along with the verified writer and reader means,
the maximum absolute error for each reader, and the NOP count and dispatch
choice for each reader. These counts include payload work, loop overhead, and periodic queue
maintenance in the calibration windows. Threaded retries, live producer/reader
spacing and coherence stalls can change the paths taken during throughput
measurement. This typed window-average calibration and the byte comparison's
per-trace-phase calibration answer different questions.

## Queue configurations and comparison limits

The current SPMC cases hold publication blocks at eight entries and cover:

| Capacity | Reader segments | Purpose |
|---:|---:|---|
| 16,384 | 2, 4, 8 | Fixed payload allocation, varying handoff frequency/headroom |
| 32,768 | 2 | Larger-ring tradeoff against 16K/four segments |

The 32K/two-segment case has 16K conservative backlog capacity versus 12K for
16K/four segments; it is a larger-headroom comparison, not an exact match.

The [byte-buffer comparison](../cpp/buffers/spmc/spmc_byte_compare.cpp)
covers variable-length broadcast records with both Bring publication policies
and optional Firedancer Tango.

The Disruptor adapter retains cached-availability batching: it publishes each
reader's position after consuming the acquired available range. Readers poll its
publication cursor instead of entering a blocking wait strategy. The producer
checks capacity before `next()` to avoid the library's internal yielding wait;
with one producer, fixed membership, and monotonically advancing gates, capacity
cannot disappear between those operations. This adds a capacity precheck and is
part of the measured adapter cost. Different reclamation/publication algorithms
still do different amounts of work despite sharing the payload and timing policy.
