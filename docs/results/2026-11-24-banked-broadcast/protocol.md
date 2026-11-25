# Comparing the broadcast publication layouts

The question is whether distributing the publication cursors changes the throughput of a fixed client workload. Measure the three C++ Bring broadcast queues and likewise/BBQ SPSC with one writer and one reader. Use the same client code and binary for all four. The Bring queues use the same capacity, payload, segment reclamation and coarse publication interval.

| Setting | Value |
| --- | --- |
| Payload and capacity | Eight 64-bit words per record, 16,384 records |
| Bring baseline | One global coarse end, one global exact tail |
| Bring with banked coarse publication | Eight coarse lines and one global fine line |
| Bring with fully banked publication | Eight coarse lines followed by eight fine lines |
| Bring geometry | Four reclamation segments, coarse stride eight. Each bank covers sixteen consecutive records, giving two coarse checkpoints per bank visit. |
| likewise/BBQ | Block size 64, SPSC, same nominal capacity |
| Placement and timing | CPU 12 writer, CPU 14 reader, different physical cores on the same L3. Time 8,388,608 delivered records (512 laps) per transfer. |

Repeat all sixteen settings from the [useful reader experiment](../2026-11-24-useful-reader/protocol.md). The producer fills every word. A sequence-only reader sums the sequence word with 0, 16, 24 or 32 additional literal NOPs. The full checksum reader sums all eight words with 0, 12, 16, 24, 32 or 48 NOPs. Starting with that same checksum, the rolling digest adds one, two, four or eight dependent multiply-and-rotate rounds with zero NOPs. Repeat the one-round digest at 12 and 24 NOPs. Counts refer to instructions added after a successful read. The benchmark client immediately retries an unavailable operation on either side.

Compare implementations within the same round and workload. Report the individual measurements and the median for each queue. The count of paired wins gives a check on variation when a few trials run substantially faster than others. For the one-round digest, also compare each paced reader with each unpadded reference doing the same useful work. A workload-specific improvement at an optimized pacing level and a win at the same pacing level answer different questions.

The collector serializes the transfers, balances queue order within settings and records cooldown, temperatures and clocks. Each process runs a separate hardware-counter replay in addition to its uninstrumented timing transfer. Backlog probes measure successful operations while the reader drains already published data. Only the counter replay couples that transfer’s execution time to its concurrent instructions, cycles and failures. The timed checksum, digest where applicable, and an additional FIFO/full-payload validation are checked independently of throughput. All results include every valid scheduled process.
