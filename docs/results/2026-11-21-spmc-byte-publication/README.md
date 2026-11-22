# Publication strategies for byte broadcast

The comparison measures three changes to Bring's SPMC byte ring. **Sealed** puts the segment seal in a publication bank. **Folded** chooses a bank using the next frame's starting byte offset. **Inline** uses the aligned frame header to publish its payload. The controls are the current eight-record bank (**Record**), size-weighted record banking (**Adaptive**, `adapt128`), and Firedancer's native AVX Tango publisher with reliable reader credits. Every implementation makes each completed record individually visible. [Ring design](https://github.com/soro/bring/blob/2965b5064063703e2e312ee8b3b671676fc28750/docs/buffers/spmc/README.md)

**Inline is the strongest candidate for tiny records and for four light readers. Folded is the strongest new option when frames must stay packed.** For 508-byte records with one or two readers, Folded beat Inline on both placements and in both padding modes. Adaptive had the highest four-reader median on the mixed trace with writer+1 padding. Application work and subscriber count both matter when choosing a default.

1. Moving the seal saves one 64-byte line per segment and one load from an empty poll. Throughput at 508 bytes stayed essentially level with Record. I would treat this as a space optimization.
2. Using the frame offset to select a bank removed the ordinal update from both endpoints and the header scan from registration. At a 512-byte encoded pitch, the selector visits a new bank every two frames. The original control updates the same bank for eight frames. Folded sustained about twice the four-reader throughput even though its successful writer retired three more instructions on the modal path.
3. Publishing in the frame header lets a reader discover availability and length from one word. Readers acquire every frame individually, including when they have fallen behind. The banked alternatives can acquire one end and drain several records from it. These differences offer a mechanism for the workload-dependent rankings. The measurements do not directly count cache-line ownership transfers.

The 42 broadcast byte-ring tests passed ten times under ThreadSanitizer and ten times under ASan/UBSan with leak checking. They cover late subscription, stalled borrows, exact-fit rollover, folded-bank aliases and stale inline headers. All nine release CTest targets passed. [Regression tests](https://github.com/soro/bring/blob/2965b5064063703e2e312ee8b3b671676fc28750/cpp/tests/buffers/spmc/test_spmc_byte_ring.cpp)

## Four-reader throughput

Each cell gives placement A / B in **millions of records published per second**, measured through delivery to the last reader. Values are medians of six trials per placement. Four readers each receive every publication. Multiplying the rate by four gives total deliveries.

| Payload | Reader work | Record | Sealed | Folded | Inline | Adaptive | Tango |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4 B | Zero | 170.6 / 172.5 | 167.0 / 173.0 | 242.6 / 242.7 | 355.7 / 344.5 | 210.3 / 213.2 | 59.0 / 59.9 |
| 4 B | Writer+1 | 194.1 / 194.3 | 196.6 / 202.0 | 250.0 / 253.1 | 372.5 / 368.4 | 218.2 / 221.6 | 54.8 / 63.5 |
| 508 B | Zero | 15.7 / 15.4 | 15.5 / 15.4 | 31.3 / 31.3 | 34.2 / 32.9 | 31.1 / 31.1 | 24.7 / 24.7 |
| 508 B | Writer+1 | 16.7 / 16.4 | 16.4 / 16.2 | 33.0 / 32.8 | 34.1 / 32.9 | 34.3 / 34.0 | 18.4 / 18.3 |
| Mixed | Zero | 21.6 / 21.8 | 21.8 / 21.9 | 33.6 / 33.9 | 85.8 / 87.0 | 43.1 / 43.6 | 46.6 / 46.4 |
| Mixed | Writer+1 | 47.6 / 49.7 | 43.9 / 46.4 | 51.8 / 49.7 | 56.5 / 55.0 | 68.9 / 70.4 | 46.8 / 46.8 |

On the matched mixed trace, the four-reader Inline trials ranged from 55.4–56.6 M/s on A and 53.6–55.4 M/s on B. Adaptive ranged from 62.8–72.1 and 38.1–71.6 M/s, respectively. On B, four of its six trials exceeded 70 M/s.

The producer fills the whole payload. Each timed subscriber reads the four-byte sequence word and maintains a checksum. Validation runs check every record's order, size and contents for every subscriber. The mixed workload cycles through 16 lengths from 8 to 4,092 bytes, averaging 393.875 bytes.

**Writer+1** gives each reader its own implementation's successful writer iteration count plus one, calibrated separately by workload and by phase. The measured loops include queue operations, payload generation, checksum, loop control and any padding dispatch. The calibration uses a prepublished backlog and verifies the schedule on held-out instruction-counter observations. Retries, segment changes and credit updates can execute different paths. Zero uses the ordinary reader. The primary probe hit the target in 2,277 of 2,304 held-out pairs. For example, the modal four-byte writer counts in table order were 31, 31, 34, 29, 37 and 38 instructions. At 508 bytes they were 117, 117, 120, 117, 123 and 129. Record and Inline had the same modal 508-byte writer count while their four-reader unpadded throughput differed by more than a factor of two. The four-byte Inline reader used four static NOPs selected before the loop and retired 30 instructions against the writer’s 29 in 127 of 128 pairs. [Calibration manifests and observed instruction pairs](calibrations.tar.gz)

The 508-byte result changes with subscriber count. Inline led with four unpadded readers, while Tango led with one and Adaptive led with two.

| Readers | Reader work | Record | Sealed | Folded | Inline | Adaptive | Tango |
| ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | Zero | 45.2 / 44.9 | 46.9 / 46.9 | 51.1 / 52.0 | 40.6 / 39.1 | 52.5 / 52.5 | 56.3 / 52.9 |
| 1 | Writer+1 | 47.7 / 48.3 | 47.4 / 47.9 | 54.0 / 55.5 | 40.5 / 39.2 | 56.3 / 56.9 | 53.6 / 50.6 |
| 2 | Zero | 24.6 / 24.6 | 25.4 / 25.0 | 46.6 / 44.2 | 37.4 / 35.4 | 47.1 / 44.4 | 40.7 / 40.2 |
| 2 | Writer+1 | 32.5 / 32.8 | 33.5 / 32.9 | 45.4 / 42.8 | 37.1 / 35.1 | 48.3 / 45.2 | 31.8 / 31.5 |

The complete matrix covers one, two and four readers. It contains 1,296 timed trials and 216 separate full-content validations. Each tiny trial publishes 16,777,216 records. Other primary trials publish 2,097,152 records, after all readers drain a 262,144-record warmup. All six policies use the same executable and occupy each timing-order position once per workload and placement. Earlier development runs used other executables and calibration paths. [Placement A trials](primary-a.jsonl.gz) · [Placement B trials](primary-b.jsonl.gz)

## Fixed pitches and bursts

Four readers. Rates use the same units and padding definitions as above. Pitch includes the four-byte length field. A single number is placement A. Paired numbers are A / B. The burst repeats fourteen 4-byte payloads followed by two 4,092-byte payloads.

| Encoded pitch | Record, zero | Folded, zero | Adaptive, zero | Record, W+1 | Folded, W+1 | Adaptive, W+1 |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 64 | 33.3 | 42.1 | 38.2 | 35.7 | 42.1 | 39.4 |
| 256 | 19.4 | 27.2 | 32.6 | 19.5 | 26.8 | 33.3 |
| 508 | 14.0 | 24.3 | 26.1 | 14.6 | 24.8 | 25.5 |
| 516 | 13.7 | 24.5 | 25.8 | 14.3 | 25.0 | 25.6 |
| 1024 | 13.7 | 22.3 | 23.4 | 15.3 | 22.1 | 25.8 |
| 2048 | 10.8 | 13.9 | 12.8 | 11.3 | 15.0 | 12.7 |
| 4096 | 10.1 | 10.9 | 10.8 | 11.0 | 12.4 | 11.4 |
| 8128 | 6.7 / 6.7 | 6.7 / 6.7 | 6.6 / 6.7 | 6.5 / 6.5 | 6.5 / 6.5 | 6.5 / 6.4 |
| 8191 | 6.0 / 6.1 | 6.0 / 6.2 | 5.9 / 6.0 | 5.9 / 6.0 | 5.9 / 6.1 | 5.9 / 6.0 |
| 8192 | 6.7 / 6.7 | 6.8 / 6.8 | 6.9 / 6.8 | 6.8 / 6.6 | 6.8 / 6.7 | 6.6 / 6.5 |
| 8193 | 6.1 / 6.0 | 6.0 / 6.1 | 6.0 / 6.0 | 6.0 / 6.0 | 6.0 / 6.0 | 5.9 / 5.8 |
| size-burst | 33.7 / 33.8 | 50.6 / 50.4 | 50.0 / 48.4 | 50.0 / 48.6 | 62.4 / 60.7 | 64.7 / 62.7 |

In a 256 KiB segment, pitches of 8,191, 8,192 and 8,193 bytes all select bank zero on every record under the folded policy. The near pitches drift by at most 32 bytes before the next segment resets the offset. At 8,128 bytes the same selector visits all eight banks. This sweep comprises 612 timed trials and 102 full-content validations. The sweep hit writer+1 in 4,882 of 5,184 held-out pairs. The least exact schedule was Adaptive at pitch 8,193, with 110 of 144 observations on target. [Raw pitch trials](pitch-sweep.jsonl.gz)

## Time to observe the final publication

Latency runs use unpadded polling readers. All readers see an empty ring before each burst. The writer timestamps the end of its final fill callback, then leaves the ring idle for at least 50 µs. The measurement ends on entry to the last subscriber's callback for that record. The producer waits for every subscriber to observe the final record before it can write again. The producer prefaults the entire arena before registering readers. Each process discards 128 warmup bursts and measures 1,024 bursts. The table gives nanoseconds to the last of four readers, as the median of four independent process percentiles on each placement. It includes publication, observation and timestamp overhead.

| Payload | Records per burst | Statistic | Record | Sealed | Folded | Inline |
| ---: | ---: | --- | ---: | ---: | ---: | ---: |
| 4 | 1 | p50 | 160 / 160 | 161 / 160 | 160 / 160 | 166 / 160 |
| 4 | 1 | p99 | 1,303 / 2,404 | 2,089 / 1,884 | 1,954 / 2,139 | 1,022 / 1,618 |
| 4 | 16 | p50 | 171 / 180 | 181 / 180 | 170 / 170 | 180 / 180 |
| 4 | 16 | p99 | 1,653 / 2,966 | 2,510 / 2,846 | 2,449 / 2,650 | 1,674 / 2,154 |
| 508 | 1 | p50 | 170 / 160 | 290 / 215 | 305 / 176 | 170 / 171 |
| 508 | 1 | p99 | 2,515 / 2,109 | 2,755 / 2,710 | 1,473 / 2,079 | 1,613 / 2,404 |
| 508 | 16 | p50 | 256 / 250 | 251 / 250 | 196 / 190 | 190 / 190 |
| 508 | 16 | p99 | 2,820 / 2,886 | 2,690 / 2,750 | 2,510 / 3,136 | 2,254 / 2,840 |

Without arena prefaulting, the 508-byte singleton last-reader p95 for Inline was 3,091 / 3,096 ns (two runs per placement), versus 261 / 261 ns in the prefaulted matrix. Record gave 255 / 256 ns and 271 / 266 ns respectively. Inline clears the next header after the timestamp and can first-touch a new page there. Attributing individual delays to page faults would require event measurements. [Same-binary prefault control](cold-508-confirmation.jsonl.gz)

Each idle reader checks every length and sequence number. The raw records include first-reader and last-reader percentiles for one and four readers, across 256 processes and 262,144 measured bursts. [Raw latency trials](final-idle.jsonl.gz)

## Reproduce

Commit `4cd424c` preserves the source layout used by these commands. [Worktree instructions](../../../README.md#reproducing-earlier-experiments)

One Ryzen 7 6800H ran with the powersave governor. Placement A pins writer/reader threads to `2,4,6,8,10`. B uses `0,10,12,14,2`. Each CPU belongs to a distinct physical core within its placement. Smaller fan-outs use the corresponding prefix. The 1 MiB logical arena is split into four segments for Bring. Tango uses a 1 MiB payload arena plus descriptors, with depths 4,096 / 1,024 / 128 for tiny / 508-byte / mixed workloads. This gives the queues different backlog capacities. Inline aligns each header to four bytes, costing zero to three padding bytes per frame. Its extra sentinel word increases the cache-line-aligned storage stride by 64 bytes per segment in this geometry. [Tango source revision, build flags and memory geometry](../2026-11-21-spmc-byte-tango/README.md)

Configure the native Tango AVX build as linked above (Clang 22.1.8, ThinLTO, mold, `-O3 -march=znver3` here). From the repository root, build both experiment targets and regenerate the successful-path instruction calibration for your binary and libc. This step requires Linux x86-64 user-mode PMU and child tracing. The runner checks the calibration and all measured executable hashes. Use new output files for each run.

```sh
cmake --build /tmp/bring-byte-bench --parallel --target spmc_byte_experiments spmc_byte_final_latency
report=docs/benchmarks/results/2026-11-21-spmc-byte-publication
sh "$report/reproduce.sh" /tmp/bring-byte-bench /tmp/bring-publication-results
```

The [reproduction script](reproduce.sh) specifies the CPU lists, seeds, calibration windows, sweep lengths and commands for each workload. The [latency driver](run-final-idle.py) reproduces the order of the four process replicates. To reproduce the cold control, run `spmc_byte_final_latency` with `--prefault 0 --bytes 508 --burst 1 --rounds 1024 --warmup 128 --idle-us 50`, once per policy and placement in forward and reverse policy order.
