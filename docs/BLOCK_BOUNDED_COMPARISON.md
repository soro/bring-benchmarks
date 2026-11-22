# Scalar queue comparison with block-bounded-queue

The one-producer, one-reader benchmark compares banked SPSC, two-tier SPSC,
one subscriber to the SPMC broadcast queue, and `block-bounded-queue` in its
lossless `RETRY_NEW` mode. Every reader receives the same ordered stream.
With more subscribers, Bring SPMC delivers each item to every subscriber.
The external queue delivers each item to one consumer. The separate 2P/2C
benchmark therefore compares it with the [two masked MPMC queues](https://github.com/soro/bring/blob/2965b5064063703e2e312ee8b3b671676fc28750/docs/queues/mpmc/masked.md).

## Building the comparison

Run these commands from the root of `bring-bench`. The `contrib/bbq`
submodule supplies the historical Folly benchmark's BBQ implementation.
The comparison below builds Martin Georgiev's queue from a separate checkout.

```sh
git submodule update --init deps/bring
git clone https://github.com/martin-r-georgiev/block-bounded-queue.git ../block-bounded-queue
git -C ../block-bounded-queue checkout 38a90ca258df3e924d803f284b4c0d6e944a201d
cmake --preset clang-mold-release -DBUILD_TESTING=OFF \
  -DBRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR="$PWD/../block-bounded-queue"
cmake --build --preset clang-mold-release --parallel --target \
  spsc_compare spsc_compare_diagnostics mpmc_compare mpmc_compare_diagnostics
```

CMake checks the upstream header's SHA-256 and generates a build-local copy with
two changes. First, it moves the payload out before releasing the consumed slot.
The upstream instruction order permits a writer to reuse a slot while a consumer
is still reading it. Second, the allocation RMW acquires the generation it
actually claims. A producer can be descheduled after its preliminary acquire
load and resume when the same physical block belongs to a later lap. The ordinary
benchmarks use that repaired revision. The historical `likewise/BBQ` benchmark
uses a different implementation. [Upstream allocation](https://github.com/martin-r-georgiev/block-bounded-queue/blob/38a90ca258df3e924d803f284b4c0d6e944a201d/src/queue/include/queue/bbq.h#L528-L541)
and [slot release](https://github.com/martin-r-georgiev/block-bounded-queue/blob/38a90ca258df3e924d803f284b4c0d6e944a201d/src/queue/include/queue/bbq.h#L618-L628).

## Workload

Each publisher submits one message at a time. On every delivery, the client sums the
first 64-bit word and optionally executes 16 inline NOP instructions. Both pads
use the same retry policy. The padding has its own compile-time specialization.
In the Clang x86-64 binary the padded one-reader inner loops contain 16 consecutive
one-byte NOPs and the unpadded loops omit them. These are ordinary NOPs. Their
cost depends on the processor, the loop around them and its code layout.

One-reader diagnostics verify every word against its expected FIFO sequence. In
the 2P/2C run each producer generates half the IDs and each consumer receives
half the total items, from either producer. Separate diagnostic binaries check
every payload word, duplicate and missing IDs across both readers, and the warmup
and measured phases. Timed binaries check item totals and verify a scalar
checksum. Diagnostic binaries count unsuccessful calls for the queues with a
try API. Disruptor performs its retries inside the library.
Workers warm up before the timer starts and the last worker to finish ends the
measurement. Diagnostics and compilation run outside the timing sweep.

All geometry is in items. At one reader, `--block` selects publication stride
in Bring (four reclamation segments) and physical block size in the external
queue. With 64-byte cache lines each external block has 320 bytes of
control storage, excluding the allocator and queue header. At capacity 16,384,
that is 640 KiB with 8 items/block and 80 KiB with 64 items/block. The masked
MPMC queues and BBQ use 32 items/block. Their corresponding control storage
is 32 KiB of per-endpoint masks for Bring and 160 KiB of per-block headers for the
external queue, before endpoint and queue-level fields. The Disruptor work pool
has a publication flag per slot and no block-size setting.

The one-reader benchmark uses the native read APIs. Bring accepts a callback
that inspects the slot in place. The external queue returns an optional value.
For the 64-byte payload, Clang emitted an out-of-line external dequeue that
copies the full payload, even though the timed checksum uses one word. The
8-byte case makes that word the entire payload. Changing payload size also changes
the ring's working set and the number of items sharing a payload cache line.

## Running the workloads

Select CPU IDs from different physical cores on the measurement host. The
one-reader runner accepts the diagnostic binary with the same arguments. Each
invocation writes to a new directory. The MPMC runner runs diagnostics first
and then records timing repetitions in a new JSONL file.

```sh
python3 cpp/queues/spsc/run_spsc_comparison.py --suite block-bounded-queue \
  --blocks 8 64 --payloads 64 --writer-cpu 2 --reader-cpu 4 \
  --items 33554432 --repetitions 5 --seed 20261120 --output /tmp/bring-one-reader-64
python3 cpp/queues/spsc/run_spsc_comparison.py --suite block-bounded-queue \
  --blocks 8 --payloads 8 --writer-cpu 2 --reader-cpu 4 \
  --items 134217728 --repetitions 5 --seed 20261121 --output /tmp/bring-one-reader-8
python3 cpp/queues/mpmc/run_mpmc_comparison.py --cpus 2,4,6,8 --items 4194304 \
  --seed 20261120 --output /tmp/bring-2p2c.jsonl
python3 cpp/queues/mpmc/run_mpmc_comparison.py --cpus 0,10,12,14 --items 16777216 \
  --seed 20261121 --output /tmp/bring-2p2c-confirmation.jsonl
```

The [November 20 results](results/2026-11-20-block-bounded/README.md) give
throughput ranges, the CPU placements and raw measurements.

The regular 2P/2C runner now includes the quiescent-reset queue, the
automatically rotating queue at its natural interval, and the repaired BBQ.
Use `--short-rotation` to include a fourth case with the same payload capacity
and a two-lap rotation interval. With 0 and 16 reader NOPs, eight timed rounds
balance both trial position and preceding case across all eight cases.

```sh
python3 cpp/queues/mpmc/run_mpmc_comparison.py --short-rotation --cpus 2,4,6,8 \
  --items 16777216 --repetitions 8 --seed 20261124 --output /tmp/bring-mpmc-rotation.jsonl
```

The [maintenance comparison](results/2026-11-20-mpmc-maintenance/README.md)
reports both CPU placements, including the forced-rollover workload.

## Disruptor work sharing

The optional `--disruptor` case uses Abc-Arbitrage's C++ port. Two publishers
claim one slot at a time with `next()`, write the payload, and publish it. Two
native `WorkProcessor` instances compete for one shared work sequence. Each
event goes to one worker. This is the topology used by the port's
[2P/2C benchmark](https://github.com/Abc-Arbitrage/Disruptor-cpp/blob/7d5b3c232a2209a3b7cb1d879b50f8aac398ac19/Disruptor.PerfTests/TwoToTwoWorkProcessorThroughputTest.cpp).
The earlier broadcast comparison uses independent subscriptions. LMAX Java
3.x provided this worker-pool API and 4.0 removed it. [LMAX changelog](https://lmax-exchange.github.io/disruptor/changelog.html)

Use the BBQ checkout from the build instructions above and install Boost
development headers. For a separate Boost installation, pass its include path
via `-DBRING_DISRUPTOR_BOOST_INCLUDE_DIR=...`.

```sh
git clone https://github.com/Abc-Arbitrage/Disruptor-cpp.git ../Disruptor-cpp
git -C ../Disruptor-cpp checkout 7d5b3c232a2209a3b7cb1d879b50f8aac398ac19
cmake --preset clang-mold-release -DBUILD_TESTING=OFF \
  -DBRING_BLOCK_BOUNDED_QUEUE_SOURCE_DIR="$PWD/../block-bounded-queue" \
  -DBRING_WORKER_POOL_DISRUPTOR_SOURCE_DIR="$PWD/../Disruptor-cpp"
cmake --build --preset clang-mold-release --parallel --target mpmc_compare mpmc_compare_diagnostics
python3 cpp/queues/mpmc/run_mpmc_comparison.py --disruptor --short-rotation --cpus 2,4,6,8 \
  --items 16777216 --repetitions 10 --seed 20261126 --output /tmp/bring-mpmc-disruptor.jsonl
```

The adapter uses the port's busy-spin reader strategy. A producer encountering a
full ring uses the port's built-in backoff. Each work processor invokes its own
handler to perform the same checksum and reader padding as the other queues.
Each has a private sequence barrier so it can stop at its quota while its peer
continues. After its last payload it exits the native worker loop before
claiming another slot, then advances its gating sequence to the phase end.
The shared work sequence and the other worker's gate continue protecting
unclaimed and in-flight events. A Disruptor worker may reserve a ticket ahead
of publication and wait for it while a peer handles a later published ticket.
The masked queues require publication before a reader can claim the next ticket.
The common delivery check is that each event reaches exactly one worker.

With `--disruptor`, eight rounds balance the four queue configurations at
both padding levels. Adding `--short-rotation` brings the full cycle to ten
rounds. The [worker-pool results](results/2026-11-20-disruptor-mpmc/README.md)
include both CPU placements and a separate link-time optimization comparison.

## Measuring the cost of the repairs

The opt-in `block-bounded-queue-unrepaired-invalid` case builds the pinned
upstream header directly. **This is an invalid concurrency baseline.** It
always emits `valid: false`. The separate `workload_checks_passed` field records the observed
checksum or diagnostic result. The runner pairs consecutive repaired and
unrepaired runs at each padding level, alternates which runs first, and
includes the masked queue on the same cores.

```sh
cmake --build --preset clang-mold-release --parallel --target \
  mpmc_compare mpmc_compare_diagnostics \
  mpmc_compare_unrepaired_invalid mpmc_compare_unrepaired_invalid_diagnostics
python3 cpp/queues/mpmc/run_mpmc_comparison.py --compare-unrepaired \
  --cpus 2,4,6,8 --items 16777216 --repetitions 8 --seed 20261122 \
  --output /tmp/bring-bbq-repair-cost.jsonl
```

The [paired results](results/2026-11-20-bbq-repair-cost/README.md) include both
CPU placements and the instruction-order difference in the timed binary.
