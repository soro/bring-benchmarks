# Masked MPMC maintenance and C++ BBQ

Both masked queues exceeded repaired BBQ in every matched round on both CPU
placements. At the default epoch length, enabling automatic cursor rotation
changed median paired throughput by −3.7% to +4.3% relative to the original.
The ordering of those two queues reversed with CPU placement at both reader
padding levels.

## Throughput

Each cell gives the median in **millions of items per second**, with the
minimum and maximum of eight runs in parentheses. CPU IDs list the two
writers first and the two readers second.

| CPUs | Reader NOPs | Original, quiescent reset | Rotating, default | Rotating, 32,768-item epoch | Repaired BBQ |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2,4,6,8 | 0 | 27.67 (27.40–27.76) | 26.66 (25.92–26.86) | 26.89 (25.15–27.62) | 21.16 (20.98–21.50) |
| 2,4,6,8 | 16 | 27.53 (26.16–27.64) | 26.63 (26.47–27.03) | 26.60 (26.47–26.80) | 20.88 (20.57–21.20) |
| 0,10,12,14 | 0 | 26.93 (26.78–27.02) | 27.63 (27.16–27.89) | 26.08 (25.42–26.31) | 21.03 (20.91–21.29) |
| 0,10,12,14 | 16 | 26.69 (26.49–26.80) | 27.82 (27.69–27.97) | 25.71 (25.45–25.87) | 20.98 (20.71–21.07) |

The original's median within-round advantage over BBQ ranged from **27.2% to
31.3%**. The default rotating queue's ranged from **25.5% to 32.5%**. Both
completed these trials within their first epoch. There was no manual reset
inside the measured interval.

The short-epoch specialization uses the same 16,384-slot ring and rotates
every two laps. Each timing sample transfers 512 epochs' worth of items. Its
paired change against the default rotating queue was +1.2% and −0.3% on the
first placement, and −5.6% and −7.7% on the second, in order of reader padding.
These percentages include the different compiled epoch limits and their effect
on code generation as well as the handoffs. The timer measures sustained
throughput over the entire sample.

## Workload and reproduction

The host reported AMD Ryzen 7 6800-series cores. Four workers used four
distinct physical cores, a 64-byte payload and 32 items per block. One release
binary built with Clang 22.1.8, `-O3 -DNDEBUG -std=gnu++23`, ran all four
cases. Each process warmed up on 65,536 items before transferring 16,777,216
timed items. Readers summed the sequence word and executed either zero or 16
NOPs on each successful dequeue. Each timing round included all eight cases.
The eight rounds balanced trial position and the preceding case within
rounds. The two placements ran sequentially.

All 128 timing trials passed both checksums. All 16 diagnostic runs verified
every payload word and exactly-once delivery across the two readers. The
diagnostic binary ran separately. The BBQ comparison used the pinned C++
`RETRY_NEW` implementation at `38a90ca258df3e924d803f284b4c0d6e944a201d`
with both local ordering repairs. See the [comparison build instructions and
repair rationale](../../BLOCK_BOUNDED_COMPARISON.md).

The current runner accepts the same workload parameters.

```sh
python3 cpp/queues/mpmc/run_mpmc_comparison.py --short-rotation --cpus 2,4,6,8 \
  --items 16777216 --repetitions 8 --seed 20261124 --output /tmp/bring-maintenance-2468.jsonl
python3 cpp/queues/mpmc/run_mpmc_comparison.py --short-rotation --cpus 0,10,12,14 \
  --items 16777216 --repetitions 8 --seed 20261125 --output /tmp/bring-maintenance-0-10-12-14.jsonl
```

Each raw row records the binary SHA-256, epoch length where applicable,
geometry, CPU IDs, checksum and time per item. Rates above use
`1000 / ns_per_item` for each trial. Paired differences use the ratio of rates
at the same placement, padding and repetition. [CPUs 2,4,6,8](cpus-2-4-6-8.jsonl)
and [CPUs 0,10,12,14](cpus-0-10-12-14.jsonl).
