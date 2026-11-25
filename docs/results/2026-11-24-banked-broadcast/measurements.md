# Throughput and instruction measurements

Each rate is the median of eight uninstrumented transfers in millions of deliveries per second. Open points show the individual runs in the figure. All four queues deliver the same 64-byte record to one subscriber. [Collection protocol](protocol.md)

![Median throughput and individual trials for four reader workloads](throughput.svg)

## Eight-word checksum and digest

| Digest rounds | Two-tier | Banked coarse | Banked pairs | likewise/BBQ |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 58.4 | 56.0 | 51.8 | 368.9 |
| 1 | 106.2 | 72.8 | 68.7 | 344.5 |
| 2 | 295.7 | 296.8 | 296.7 | 288.2 |
| 4 | 170.2 | 163.9 | 164.0 | 86.8 |
| 8 | 86.9 | 89.3 | 87.0 | 47.1 |

## One digest round with pacing

| Reader NOPs | Two-tier | Banked coarse | Banked pairs | likewise/BBQ |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 106.2 | 72.8 | 68.7 | 344.5 |
| 12 | 428.3 | 291.2 | 434.6 | 302.3 |
| 24 | 341.2 | 344.7 | 344.1 | 273.4 |

## Sequence word

| Reader NOPs | Two-tier | Banked coarse | Banked pairs | likewise/BBQ |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 49.8 | 51.8 | 45.9 | 336.6 |
| 16 | 189.7 | 92.6 | 77.2 | 333.6 |
| 24 | 400.9 | 415.7 | 407.9 | 303.9 |
| 32 | 349.3 | 354.0 | 357.4 | 259.7 |

## Eight-word checksum

| Reader NOPs | Two-tier | Banked coarse | Banked pairs | likewise/BBQ |
| ---: | ---: | ---: | ---: | ---: |
| 0 | 58.4 | 56.0 | 51.8 | 368.9 |
| 12 | 422.0 | 328.2 | 232.7 | 324.8 |
| 16 | 381.1 | 429.0 | 442.2 | 308.8 |
| 24 | 361.6 | 364.6 | 362.4 | 283.4 |
| 32 | 312.2 | 316.3 | 316.3 | 257.3 |
| 48 | 246.8 | 246.8 | 245.7 | 211.7 |

## Banked queue comparisons

Each cell gives wins across eight within-round comparisons, then the median paired throughput change. The reference always performs the same digest and checksum work. The zero-NOP reference rows isolate how a paced banked reader compares with a peer left at its native setting.

| Reader workload | Reference | Banked coarse | Banked pairs |
| --- | --- | ---: | ---: |
| Sequence word | Two-tier | 6/8 (+2.9%) | 0/8 (-6.7%) |
| Sequence word | likewise/BBQ | 0/8 (-84.9%) | 0/8 (-86.3%) |
| Checksum | Two-tier | 5/8 (+1.4%) | 1/8 (-9.5%) |
| Checksum | likewise/BBQ | 0/8 (-85.0%) | 0/8 (-85.7%) |
| Digest ×1 | Two-tier | 3/8 (-21.4%) | 2/8 (-35.6%) |
| Digest ×1 | likewise/BBQ | 0/8 (-79.0%) | 0/8 (-80.1%) |
| Digest ×2 | Two-tier | 4/8 (-0.6%) | 5/8 (+0.7%) |
| Digest ×2 | likewise/BBQ | 5/8 (+2.5%) | 7/8 (+3.1%) |
| Digest ×4 | Two-tier | 0/8 (-3.9%) | 0/8 (-3.7%) |
| Digest ×4 | likewise/BBQ | 8/8 (+88.6%) | 8/8 (+88.8%) |
| Digest ×8 | Two-tier | 8/8 (+2.9%) | 5/8 (+0.0%) |
| Digest ×8 | likewise/BBQ | 8/8 (+89.8%) | 8/8 (+84.5%) |
| Digest ×1 + 12 NOPs | Two-tier | 3/8 (-29.3%) | 5/8 (+2.0%) |
| Digest ×1 + 12 NOPs | likewise/BBQ | 4/8 (-4.8%) | 6/8 (+44.4%) |
| Digest ×1 + 12 NOPs | Two-tier · zero NOPs | 6/8 (+99.1%) | 6/8 (+322.7%) |
| Digest ×1 + 12 NOPs | likewise/BBQ · zero NOPs | 4/8 (-16.6%) | 6/8 (+27.4%) |

## Native reader and writer costs

In the backlog measurements, the writer fills each burst before the reader drains it. Counters cover successful operations and the client work over three five-lap windows per process. The concurrent replay counts instructions, cycles and unsuccessful attempts on the worker threads over a separate, full-length transfer. Rates in the throughput tables come from the uninstrumented transfer. Medians below divide each counter by delivered records before combining runs.

| Work | Queue | Backlog instructions W / R | Live instructions W / R | Live cycles W / R | Failed writes / empty reads |
| --- | --- | ---: | ---: | ---: | ---: |
| Sequence | Two-tier | 22.30 / 13.12 | 22.26 / 26.86 | 64.72 / 64.85 | 0.0000 / 0.1730 |
| Sequence | Banked coarse | 22.42 / 13.14 | 22.38 / 27.05 | 59.79 / 59.94 | 0.0000 / 0.1902 |
| Sequence | Banked pairs | 24.42 / 13.14 | 24.38 / 26.85 | 64.96 / 65.08 | 0.0000 / 0.1547 |
| Sequence | likewise/BBQ | 22.84 / 24.45 | 22.80 / 24.91 | 7.71 / 7.67 | 0.0000 / 0.0287 |
| Checksum | Two-tier | 22.30 / 19.12 | 22.26 / 30.50 | 53.03 / 53.18 | 0.0000 / 0.1662 |
| Checksum | Banked coarse | 22.42 / 19.14 | 22.38 / 30.74 | 52.46 / 52.61 | 0.0000 / 0.1503 |
| Checksum | Banked pairs | 24.42 / 19.14 | 24.38 / 30.89 | 57.53 / 57.67 | 0.0000 / 0.1330 |
| Checksum | likewise/BBQ | 22.84 / 30.47 | 22.80 / 30.54 | 7.73 / 7.72 | 0.0000 / 0.0088 |
| Digest ×1 | Two-tier | 22.30 / 22.12 | 22.26 / 30.34 | 38.27 / 38.41 | 0.0000 / 0.1307 |
| Digest ×1 | Banked coarse | 22.42 / 22.14 | 22.38 / 30.19 | 38.27 / 38.42 | 0.0000 / 0.1114 |
| Digest ×1 | Banked pairs | 24.42 / 22.14 | 24.38 / 31.36 | 44.77 / 44.91 | 0.0000 / 0.1175 |
| Digest ×1 | likewise/BBQ | 22.84 / 32.47 | 22.80 / 32.56 | 8.38 / 8.39 | 0.0000 / 0.0099 |
| Digest ×8 | Two-tier | 22.30 / 36.12 | 130.66 / 36.63 | 34.17 / 34.40 | 6.7376 / 0.0267 |
| Digest ×8 | Banked coarse | 22.42 / 36.14 | 124.97 / 36.57 | 33.19 / 33.47 | 6.3758 / 0.0221 |
| Digest ×8 | Banked pairs | 24.42 / 36.14 | 122.98 / 36.68 | 34.16 / 34.40 | 6.1282 / 0.0256 |
| Digest ×8 | likewise/BBQ | 22.84 / 46.47 | 137.62 / 46.38 | 63.48 / 63.76 | 2.1629 / 0.0000 |

The complete tables include minimum and maximum throughput for each cell, counter-replay throughput, median effective core clocks across entire worker processes, every pair of implementations at the same padding, and every paced setting against all four unpadded readers doing the same useful work. [Summary and counters](summary.csv) · [Paired comparisons](pairs.csv) · [Individual trials](raw/trials.jsonl.gz)
