# SPSC byte-ring publication comparison

Record banking led on the stream of 512-byte encoded frames. On the mixed-size
stream, indexing by byte offset at a 64-byte stride beat record indexing in
all 32 paired timing trials. The small-record control also favored byte indexing,
even though both policies selected exactly the same banks.

## Throughput

Rates are median **millions of records delivered per second** across eight
rounds. CPU pairs list the writer first. All configurations use a 1 MiB byte
arena, four reclamation segments, a four-byte frame header, and individual
publication. `Single` has one publication line per segment. Both byte-indexed
configurations and the record-indexed configuration have eight lines per
segment. The last column switches banks every eight records.

| CPUs | Payload trace | Reader NOPs | Single | Byte, 64 B stride | Byte, 4 KiB stride | Record |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2, 4 | Small | 0 | 343.3 | 363.3 | 354.8 | 336.1 |
| 2, 4 | Small | 16 | 348.6 | 332.7 | 356.9 | 305.3 |
| 2, 4 | Mixed | 0 | 61.3 | 69.2 | 68.6 | 61.9 |
| 2, 4 | Mixed | 16 | 63.0 | 74.9 | 70.1 | 61.2 |
| 2, 4 | 508 B | 0 | 42.8 | 39.6 | 42.4 | 48.1 |
| 2, 4 | 508 B | 16 | 42.3 | 45.0 | 49.5 | 50.4 |
| 0, 10 | Small | 0 | 333.4 | 351.0 | 341.3 | 323.4 |
| 0, 10 | Small | 16 | 339.7 | 339.7 | 341.6 | 302.2 |
| 0, 10 | Mixed | 0 | 58.6 | 67.5 | 67.5 | 60.0 |
| 0, 10 | Mixed | 16 | 60.3 | 73.2 | 69.8 | 61.8 |
| 0, 10 | 508 B | 0 | 42.0 | 39.7 | 42.3 | 49.2 |
| 0, 10 | 508 B | 16 | 41.2 | 44.5 | 48.7 | 50.1 |

## What each trace exercises

- **Small.** A four-byte payload plus its header occupies eight bytes. Grouping
  eight records and grouping 64 encoded bytes therefore yield the same bank
  sequence on both endpoints. Byte indexing derives its bank from the offset
  already needed for addressing. Record indexing also tracks a private ordinal.
  Their throughput difference shows that bank selection alone cannot explain
  the timings. The runs did not measure instruction costs or cache-line transfers.
- **Mixed.** The repeating payload lengths were 8, 65, 16, 251, 8, 13, 60,
  4092, 29, 8, 508, 61, 124, 9, 1019 and 31 bytes. Eight frames averaged
  3,183 encoded bytes. Both byte strides were faster than record indexing by
  the median on each placement and padding setting. This is one deterministic
  size distribution.
- **508 bytes.** Every frame occupies 512 bytes. A 64-byte stride with eight
  banks sends every frame to bank zero. The 4 KiB stride and record indexing
  both rotate after eight frames. Record indexing beat the single bank in
  all 32 matched trials. With reader padding the 4 KiB stride closed most of
  the gap, coming within 2–3% of record indexing by paired medians.

With an initially idle reader, the same framing arithmetic applies to every
policy. The ring fits 131,072 small records (524,288 payload bytes), 2,631
records from the start of the mixed trace (1,033,949 payload bytes), or
2,048 of the 508-byte records (1,040,384 payload bytes). The mixed trace
leaves 4,103 bytes of unused segment tails at that point.

## Measurement and reproduction

Commit `4cd424c` preserves the source layout used by these commands. [Worktree instructions](../../../README.md#reproducing-earlier-experiments)

Clang 22.1.8 built one x86-64 release binary with `-O3 -DNDEBUG` for an AMD
Ryzen 7 6800-series host with a shared 16 MiB L3. The CPU governor was
`powersave`. Each pair used distinct physical cores. The two placements ran
sequentially. The writer filled the full payload in place. The timed reader
summed the four-byte sequence field and optionally executed 16 NOPs after each
delivery. Retry loops used no pause instructions. Each run drained 524,288
warmup records before timing. The small trace used 50,331,648 measured
records and the other traces used 8,388,608 each. Timed intervals ranged from
109 to 231 ms.

The runner shuffled workloads and balanced policy order within each four-round
cycle. All 384 timed runs passed their checksum checks. Before timing each
placement, every configuration ran a separate sequence, length and full-payload
check over warmup and 262,147 further records. All 48 validation runs passed.
The raw rows include useful payload bytes/s, durations per record, round,
geometry, padding and executable SHA-256. [CPUs 2 and 4](cpus-2-4.jsonl) ·
[CPUs 0 and 10](cpus-0-10.jsonl)

```sh
cmake --preset clang-mold-release -DBRING_BUILD_BENCHMARKS=ON
cmake --build --preset clang-mold-release --target spsc_byte_compare
python3 cpp/benchmarks/run_spsc_byte_comparison.py --writer-cpu 2 --reader-cpu 4 --output /tmp/byte-ring-2-4.jsonl
python3 cpp/benchmarks/run_spsc_byte_comparison.py --writer-cpu 0 --reader-cpu 10 --seed 20261121 --output /tmp/byte-ring-0-10.jsonl
```
