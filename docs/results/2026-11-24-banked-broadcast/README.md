# Banked SPMC broadcast queues and likewise/BBQ

This comparison uses one producer, one subscriber and 64-byte records. It measures Bring’s original two-tier broadcast queue, banked coarse publication with a global fine cursor, fully banked coarse/fine pairs, and likewise/BBQ’s block-64 SPSC queue. The three Bring implementations use four reclamation segments and a coarse stride of eight. The two banked implementations use eight banks of sixteen records each. The producer and reader run on separate physical cores sharing L3 on a Ryzen 7 6800H. [Workloads and measurement protocol](protocol.md)

## Results

**The baseline remains the best default of the three Bring queues for these workloads.** Both banked layouts remained slow when the reader ran just the unpadded sequence or checksum. All three Bring queues reached approximately 296 M/s with two useful digest rounds, and all three substantially outperformed BBQ at four and eight rounds with a tight-retrying producer. Fully banked publication changed the amount of pacing needed to reach high throughput.

| Reader workload | Two-tier | Banked coarse, global fine | Banked pairs | likewise/BBQ |
| --- | ---: | ---: | ---: | ---: |
| Sequence word | 49.8 | 51.8 | 45.9 | 336.6 |
| Eight-word checksum | 58.4 | 56.0 | 51.8 | 368.9 |
| Checksum + 12 NOPs | 422.0 | 328.2 | 232.7 | 324.8 |
| Checksum + 16 NOPs | 381.1 | 429.0 | 442.2 | 308.8 |
| One digest round + 12 NOPs | 428.3 | 291.2 | 434.6 | 302.3 |
| Four digest rounds | 170.2 | 163.9 | 164.0 | 86.8 |
| Eight digest rounds | 86.9 | 89.3 | 87.0 | 47.1 |

Rates are median millions of records delivered per second across eight rounds. For checksum + 16 NOPs, fully banked beat the baseline in seven of eight pairs, with a median paired gain of 11%. At 12 NOPs it won one of eight and its median paired change was −28%. Adding one useful digest round to the checksum changes the comparison again. At that workload with 12 NOPs, fully banked narrowly led the baseline on median, but its individual runs ranged from 50.5 to 447.0 M/s versus 338.8 to 441.5 M/s for the baseline. Against BBQ doing the same one-round digest with its reader left unpadded (344.5 M/s), fully banked won six of eight pairs. [Every workload and all individual runs](measurements.md) · [Paired changes](pairs.csv)

Banking helps separate the control lines when a reader trails into a different bank. A reader at the writer’s position still queries the active bank. A reader farther behind can also get a shorter grant from its own coarse bank than from the global completed end. These are design tradeoffs consistent with the results. The throughput sweep does not count cache-line transfers or measure the subscribers’ distances directly. Other bank widths and multiple subscribers may change the ordering.

All 512 scheduled processes passed validation. Launch temperatures were 42.6–48 °C, with a highest sampled temperature of 49 °C. [Throughput plot](throughput.svg) · [Per-role counters](summary.csv) · [Raw archive with library source snapshot](raw/SHA256SUMS) · [Reproduction](reproduce.md)

## What changes in the queue?

All three Bring readers keep the same local acquired range and segment pin. When that range is exhausted, a banked reader computes the bank from its next unread position, checks the coarse cursor and falls back to the exact cursor if necessary. For fully banked pairs, the exact cursor lies eight cache lines past the selected coarse cursor. The writer publishes every scalar record through its fine cursor and also stores a coarse end at each checkpoint. Subscribers can discover a final partial block when the writer stops.

| Common scalar path, instructions per record in this binary | Two-tier | Banked coarse | Banked pairs |
| --- | ---: | ---: | ---: |
| Writer between checkpoints | 22 | 22 | 24 |
| Writer at a coarse checkpoint | 24 | 25 | 27 |
| Checksum reader with a cached grant | 19 | 19 | 19 |
| Native checksum reader retrying empty | 23 | 25 | 26 |

The bank selection is outside the cached read path. The fine cursor load is conditional in all three versions. Disassembly of the baseline and BBQ preserved the ordinary instruction paths measured in the [preceding two-queue comparison](../2026-11-24-useful-reader/README.md). [Compiled paths and binary identity](assembly.md)

The figures and tables treat the sequence sum, full checksum, and dependent rolling digest as different client workloads. NOPs are extra pacing after a successful read. Within each comparison all four clients perform the same useful calculation. The core pair, 64-byte payload and publication geometry determine the scope of these results. Benchmark rates for multiple subscribers would address a different workload, and likewise/BBQ’s SPSC queue admits one reader.
