# SPSC byte records against Aeron and Quill

Quill delivered the most four-byte records per second. Bring's record-banked
ring led on 508-byte payloads. Aeron beat record banking on the mixed-size
stream with ThinLTO. A follow-up using Bring's 64-byte publication stride
closed the mixed-size gap on both CPU placements.

## Throughput

Median millions of records delivered per second over eight rounds. CPUs are
writer, reader. Each executable includes every queue. The main comparison uses
Clang 22.1.8 with ThinLTO for both C and C++.

| CPUs | Payload | Reader NOPs | Bring single bank | Bring record banking | Aeron C | Quill |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 2, 4 | 4 B | 0 | 339.0 | 340.7 | 166.1 | **553.2** |
| 2, 4 | 4 B | 16 | 473.1 | 295.9 | 155.5 | **483.7** |
| 2, 4 | Mixed | 0 | 62.5 | 60.9 | **71.6** | 60.7 |
| 2, 4 | Mixed | 16 | 61.5 | 62.2 | **69.0** | 59.5 |
| 2, 4 | 508 B | 0 | 42.9 | **48.0** | 37.4 | 41.6 |
| 2, 4 | 508 B | 16 | 42.3 | **49.5** | 37.2 | 43.9 |
| 0, 10 | 4 B | 0 | 325.2 | 330.9 | 151.8 | **540.4** |
| 0, 10 | 4 B | 16 | 454.1 | 292.6 | 151.3 | **470.8** |
| 0, 10 | Mixed | 0 | 56.8 | 59.6 | **66.6** | 57.3 |
| 0, 10 | Mixed | 16 | 58.5 | 59.8 | **66.1** | 56.8 |
| 0, 10 | 508 B | 0 | 41.9 | **47.5** | 36.6 | 39.9 |
| 0, 10 | 508 B | 16 | 40.8 | **48.4** | 36.6 | 39.8 |

Record banking took first place in all 32 matched 508-byte trials. Quill beat
record banking in all 32 four-byte trials, including the unpadded runs where
they hold the same number of records. Padding narrowed Quill's lead over the
single-bank control. Throughput alone does not distinguish instruction costs,
reader/writer distance, and coherence traffic. [CPUs 2 and 4](thinlto-cpus-2-4.jsonl) · [CPUs 0 and 10](thinlto-cpus-0-10.jsonl)

### Mixed-size follow-up

The [earlier publication comparison](../2026-11-20-spsc-byte-ring/README.md)
favored a 64-byte stride on this trace. These are fresh, matched runs with
that variant added in place of the single-bank control, using the same ThinLTO
binary. Both Bring variants have eight banks per segment. One derives the bank
from the starting byte offset, the other switches every eight records.

| CPUs | Reader NOPs | Bring, 64 B stride | Bring, record banking | Aeron C | Quill |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2, 4 | 0 | 68.7 | 61.1 | 70.9 | 59.3 |
| 2, 4 | 16 | 72.1 | 62.1 | 71.6 | 59.6 |
| 0, 10 | 0 | 65.5 | 57.3 | 65.4 | 55.7 |
| 0, 10 | 16 | 67.9 | 58.2 | 63.6 | 55.7 |

On CPUs 2 and 4 the 64-byte stride beat Aeron in two of eight unpadded
rounds and five of eight padded rounds. On CPUs 0 and 10 those counts were
five and eight. The unpadded ranking depends on placement. [CPUs 2 and 4](mixed-cpus-2-4.jsonl) · [CPUs 0 and 10](mixed-cpus-0-10.jsonl)

### Effect of linking the C implementation

The ordinary release build on CPUs 2 and 4 gave the following medians with
the same inputs, trial ordering, and compiler. Disassembly of the executable
shows calls to Aeron's claim, commit and read functions and an indirect
call to the consumer callback. With ThinLTO the timed reader inlines both
the read and the callback. The writer still calls Aeron's internal capacity
helper. The large gain for Aeron on the four-byte trace is consistent with
the importance of the call boundary there. The change in the Bring single-bank
result under padding shows that the build also affected header-only code.
This experiment measures the net effect of changing the build.

| Payload | Reader NOPs | Bring single bank | Bring record banking | Aeron C | Quill |
| --- | ---: | ---: | ---: | ---: | ---: |
| 4 B | 0 | 347.0 | 331.3 | 128.1 | 555.9 |
| 4 B | 16 | 342.7 | 301.3 | 128.0 | 518.3 |
| Mixed | 0 | 60.2 | 61.6 | 63.1 | 62.8 |
| Mixed | 16 | 61.9 | 61.5 | 62.3 | 65.3 |
| 508 B | 0 | 42.9 | 48.4 | 37.1 | 42.6 |
| 508 B | 16 | 42.2 | 50.4 | 36.8 | 43.6 |

All three release-build traces and both padding settings are available in the
[ordinary release trials](release-cpus-2-4.jsonl).

## Framing, publication and capacity

- **Bring** uses four 256 KiB segments. The writer release-stores a complete
  record's end offset, and the reader can use that observation to consume a
  prefix. The single-bank control updates one line per segment. The record
  policy updates one of eight lines. Both reclaim whole segments.
- **Aeron 1.53.3** uses the native C SPSC ring with message type 1. The writer
  claims space, fills it in place and commits. The reader polls the next
  header's length and calls the consumer in place with a one-message read
  limit. Each read that advances returns credit. A read of wrap padding alone
  advances the head and delivers zero messages. Aeron uses an eight-byte record
  header, eight-byte alignment, and a 768-byte control trailer beyond the
  logical ring. [Pinned implementation](https://github.com/aeron-io/aeron/blob/377943bcb8256fa5279fc4e5c6d9f2a076294222/aeron-client/src/main/c/concurrent/aeron_spsc_rb.c) · [Record layout](https://github.com/aeron-io/aeron/blob/377943bcb8256fa5279fc4e5c6d9f2a076294222/aeron-client/src/main/c/concurrent/aeron_rb.h)
- **Quill v13.1.0** uses the bounded C++ queue directly. The adapter prefixes
  the same four-byte unaligned length as Bring and commits every record. It
  uses Quill's cached write reservation and refreshes the reader cursor on
  shortage. The reader returns credit at the default 5% threshold or when
  it reaches its cached writer position. The queue requests 2 MiB of backing
  storage for 1 MiB of logical capacity so a record can extend past the end.
  Only the crossing suffix uses that second half. [Pinned implementation](https://github.com/odygrd/quill/blob/78c0696c5be589488d882c280796dfa06bdcd492/include/quill/core/BoundedSPSCQueue.h)

The fill probe starts with an empty 1 MiB logical arena and an idle reader,
then stops on the first refused record. Entries show **records / useful payload
bytes**. The mixed trace starts at the first element of the sequence. Aeron
needs room for a following record header, and Bring can leave space at segment
ends. Quill can use its entire logical capacity for the two uniform traces.

| Payload | Bring, either policy | Aeron C | Quill |
| --- | ---: | ---: | ---: |
| 4 B | 131,072 / 524,288 | 65,535 / 262,140 | 131,072 / 524,288 |
| Mixed | 2,631 / 1,033,949 | 2,588 / 1,019,741 | 2,632 / 1,038,041 |
| 508 B | 2,048 / 1,040,384 | 2,016 / 1,024,128 | 2,048 / 1,040,384 |

A 508-byte payload advances Bring and Quill by 512 bytes, Aeron by 520 bytes.
The data measure each queue at the same application workload and logical
capacity. [Measured capacities](capacity.jsonl)

## Method and reproduction

Commit `4cd424c` preserves the source layout used by these commands. [Worktree instructions](../../../README.md#reproducing-earlier-experiments)

The writer initialized every payload byte in place. The timed reader summed
the four-byte sequence number and executed zero or sixteen inline NOPs inside
the callback. Each delivery made one record available to the client. Neither
retry loop added a pause. The mixed trace repeats 8, 65, 16, 251, 8, 13, 60,
4092, 29, 8, 508, 61, 124, 9, 1019 and 31 payload bytes. Every process drained
524,288 warmup records, then timed until both endpoints finished. The four-byte
trace timed 50,331,648 records and each other trace timed 8,388,608.

Placements and builds ran sequentially on an x86-64 AMD Ryzen 7 6800-series
machine with a shared 16 MiB L3 and the powersave governor. Within a placement
the runner shuffled workloads and balanced queue order in four-round cycles.
All 704 timed runs passed their checksums. All 88 separate validation runs
checked sequence, record length, and full payload over the warmup and an
additional 262,147 records. JSONL rows include the binary hash, placement,
padding, round, ns/record and useful payload bytes/s.

Run the following from the repository root using fresh paths for the dependency
checkouts and output files.

```sh
git clone --depth 1 --branch 1.53.3 https://github.com/aeron-io/aeron.git /tmp/bring-aeron
git clone --depth 1 --branch v13.1.0 https://github.com/odygrd/quill.git /tmp/bring-quill
cmake --preset clang-mold-release -B /tmp/bring-byte-lto -DBRING_BUILD_TESTS=OFF \
  -DBRING_BUILD_BENCHMARKS=ON -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON \
  -DBRING_AERON_SOURCE_DIR=/tmp/bring-aeron -DBRING_QUILL_SOURCE_DIR=/tmp/bring-quill
cmake --build /tmp/bring-byte-lto --parallel --target spsc_byte_compare
binary=/tmp/bring-byte-lto/cpp/benchmarks/spsc_byte_compare
runner=cpp/benchmarks/run_spsc_byte_comparison.py
python3 "$runner" --binary "$binary" --policies single record aeron quill \
  --writer-cpu 2 --reader-cpu 4 --output /tmp/byte-external-2-4.jsonl
python3 "$runner" --binary "$binary" --policies single record aeron quill \
  --writer-cpu 0 --reader-cpu 10 --seed 20261121 --output /tmp/byte-external-0-10.jsonl
python3 "$runner" --binary "$binary" --policies byte record aeron quill --trace mixed \
  --writer-cpu 2 --reader-cpu 4 --seed 20261122 --output /tmp/byte-mixed-2-4.jsonl
python3 "$runner" --binary "$binary" --policies byte record aeron quill --trace mixed \
  --writer-cpu 0 --reader-cpu 10 --seed 20261123 --output /tmp/byte-mixed-0-10.jsonl
"$binary" --policy aeron --trace small --capacity-probe
```

For the ordinary release repeat, configure a separate build with
`CMAKE_INTERPROCEDURAL_OPTIMIZATION=OFF` and run the first four-policy
comparison on CPUs 2 and 4. Both external dependencies are optional.
