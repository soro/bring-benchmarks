# Benchmark measurements

These runs describe the binaries and hardware recorded with each experiment. Use the [benchmark instructions](../../README.md) to measure the current checkout. Reader padding varies by experiment. A fixed number of NOPs and padding calibrated to each implementation's writer answer different questions.

| Workload | Measurements |
| --- | --- |
| SPSC and single-reader broadcast | [Banked and two-tier SPSC, one-subscriber SPMC and repaired BBQ](2026-11-20-block-bounded/README.md). The earlier [SPSC publication sweep](2026-10-08-publication/README.md) includes assembly and validation. A concurrent layout job affected its timing. |
| Broadcast queue | [Queue-only fast-path instruction counts from assembly](2026-10-09-queue-instructions/summary.json), [reader padding](2026-10-09-reader-padding/experiment-summary.json), [Disruptor padding](2026-10-09-disruptor-padding/experiment-summary.json), [cursor-update frequency](2026-10-09-cursor-causality/experiment-summary.json), [harness audit](2026-10-09-broadcast-audit/audit-summary.json) and [payload-work sensitivity](2026-10-09-bbq-workload/experiment-summary.json). |
| MPMC work sharing | [Both masked queues and repaired BBQ across rotation intervals](2026-11-20-mpmc-maintenance/README.md) and [the Disruptor worker-pool comparison](2026-11-20-disruptor-mpmc/README.md). |
| SPSC byte buffers | [Record banking against Aeron C and Quill](2026-11-20-spsc-byte-external/README.md) and [the effect of caching segment bases](2026-11-20-spsc-byte-cached/README.md). |
| Broadcast byte buffers | [Size-weighted banking, inline headers and Tango](2026-11-21-spmc-byte-publication/README.md) and [how matching reader work affects larger records](2026-11-21-spmc-byte-large-records/README.md). |

The six archived producer functions in the October 9 BBQ workload study each had identical assembly across the checksum, load64 and control cases. Commit `01d606f` contains all 18 producer dumps. The [experiment summary](2026-10-09-bbq-workload/experiment-summary.json) records the instruction counts.

Mixed runs retain their original observations, including retired controls, so their paired comparisons can be checked. Earlier prototype-only studies, diagnostic source snapshots and drivers are available in this repository at commit `d73d378`. For example, `git ls-tree --name-only d73d378:docs/results` lists the earlier experiments.
