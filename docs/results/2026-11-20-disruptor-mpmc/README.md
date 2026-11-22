# Two producers and two competing consumers

## Throughput

Rates are median millions of messages per second across ten trials. CPU IDs
list the two writers first and the two readers second. The short rotating
configuration hands off every 32,768 messages. The default rotating configuration
and the original masked queue run within a single epoch in this workload.

| Build | CPUs | Reader NOPs | Masked | Rotating | Rotating, short | Repaired BBQ | Disruptor workers |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Release | 2,4,6,8 | 0 | 27.75 | 26.27 | 26.05 | 20.80 | 11.14 |
| Release | 2,4,6,8 | 16 | 27.51 | 26.23 | 25.93 | 20.55 | 11.21 |
| Release | 0,10,12,14 | 0 | 27.31 | 27.57 | 25.67 | 20.84 | 11.93 |
| Release | 0,10,12,14 | 16 | 27.28 | 27.44 | 25.46 | 20.79 | 12.09 |
| Release + ThinLTO | 2,4,6,8 | 0 | 26.62 | 26.01 | 25.48 | 20.49 | 11.68 |
| Release + ThinLTO | 2,4,6,8 | 16 | 26.46 | 25.93 | 25.78 | 20.07 | 11.62 |

The ordinary rotating queue and the quiescent-reset queue traded places with
CPU placement. Both exceeded repaired BBQ and the Disruptor worker pool at
both padding levels. For the four standard-build conditions, the median of the
within-round rate ratios to Disruptor ranged from 2.24× to 2.49× for the
original, 2.27× to 2.33× for default rotation, and 1.71× to 1.87× for BBQ.
The ThinLTO repeat on the first placement raised Disruptor's medians by 4.8%
unpadded and 3.7% padded. Both masked queues retained more than twice its
throughput in that build. These are sustained transfer rates. Individual
operation and rollover latency remain unmeasured.

## What the Disruptor case measures

The candidate is the native Abc-Arbitrage C++ multi-producer sequencer with
two native work processors. They share a work sequence and deliver each event
to a single reader. The port's own 2P/2C example uses these same building
blocks. Its ring holds 16,384 slots and uses a publication flag per slot.
The two masked queues and repaired C++ BBQ use the same payload capacity with
32 slots per block. [Upstream 2P/2C example](https://github.com/Abc-Arbitrage/Disruptor-cpp/blob/7d5b3c232a2209a3b7cb1d879b50f8aac398ac19/Disruptor.PerfTests/TwoToTwoWorkProcessorThroughputTest.cpp)

Writers call the native `next()` and `publish()`. Readers use the upstream
busy-spin strategy and its work-handler callback. The producer's built-in
backoff on a full ring can yield or sleep. The other candidates use caller
retries. Disruptor retry counts are recorded as `null` because its library
handles them internally. The ordinary unpadded callback compiles to a payload
load, a checksum add, a quota decrement, a branch and a return in the standard
Clang release binary. End-of-phase shutdown is out of line. The padded handler
executes 16 additional NOPs. This describes the client callback, excluding the
native claim, wait and publication logic around it.

Each reader consumes half the events in each phase. Its private barrier lets
it stop at its own quota while the peer continues. The exception that exits
the worker loop occurs once per worker per nonempty phase. The timer includes
the two worker exits at the end of the timed phase. The separate
[small-ring regression](https://github.com/soro/bring/blob/2965b5064063703e2e312ee8b3b671676fc28750/cpp/tests/queues/mpmc/test_disruptor_work_sharing.cpp)
exercises an empty warmup, restart, and a worker finishing while its peer
still has more than one full ring of events to consume.

## Reproduction

The host exposed AMD Ryzen 7 6800-series cores. The four workers ran on four
distinct physical cores. Each timing process warmed up on 65,536 messages
and then transferred 16,777,216 64-byte messages. The client sums each
sequence word. Diagnostic processes separately check every payload word and
both workers' deliveries for duplicate or missing IDs. Every round includes
all five configurations at both padding levels. Ten rounds balance trial
position and the preceding configuration within rounds.
All 300 timing processes passed their warmup and timed checksum checks.
All 30 diagnostics passed the full-payload and exactly-once checks.

Use the [build and run instructions](../../BLOCK_BOUNDED_COMPARISON.md#disruptor-work-sharing).
The normal build used Clang 22.1.8, `-O3 -DNDEBUG -std=gnu++23`, mold, and
Boost 1.90 headers. Disruptor-cpp was built unmodified from
`7d5b3c232a2209a3b7cb1d879b50f8aac398ac19`. The BBQ pin was
`38a90ca258df3e924d803f284b4c0d6e944a201d` with the two build-local
ordering repairs. The ThinLTO build used a separate build directory and
`-DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON` for the harness and native
library together. All three sweeps ran sequentially.

The raw records include the binary SHA-256, elapsed ns per message, checksum,
and validity. Compute rates as `1000 / ns_per_item` for each timing record
before taking its group median. The seed was 20261126 for
[CPUs 2,4,6,8](cpus-2-4-6-8.jsonl) and the [ThinLTO repeat](thinlto-cpus-2-4-6-8.jsonl),
and 20261127 for [CPUs 0,10,12,14](cpus-0-10-12-14.jsonl).
