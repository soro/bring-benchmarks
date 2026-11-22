# SPSC Consumer Work Sweep

Environment:

- Date: 2026-06-10
- Binary: `../target/release/benchmark_spsc`
- Items: `50_000_000`
- Repetitions: `5` unless noted otherwise
- Validation: enabled
- Queue size: `16_384`
- Reader segments: `4`
- Bring write block size: `4`
- Writer core: `0`
- Reader core: `2`

`--consumer-work N` adds dependent integer work on the reader side after a
successful read. It does not change the checksum and does not add matching work
to the writer.

## Noncopying Bring Variants

Best `ns/item`, 50M items, 5 repetitions:

| consumer_work | bring_write_view | bring_block_array_write_view | winner |
|---:|---:|---:|---|
| 5 | 3.161 | 3.149 | tie |
| 6 | 3.487 | 3.659 | bring_write_view |
| 7 | 4.024 | 4.035 | tie |
| 8 | 4.367 | 4.467 | bring_write_view |
| 10 | 5.164 | 5.430 | bring_write_view |
| 12 | 6.557 | 6.784 | bring_write_view |
| 16 | 8.773 | 8.926 | bring_write_view |
| 24 | 13.879 | 14.561 | bring_write_view |
| 32 | 21.370 | 21.328 | tie |

Earlier 3-repetition sweep for `bring_block_array_write_view`:

| consumer_work | best ns/item |
|---:|---:|
| 0 | 7.478 |
| 1 | 7.366 |
| 2 | 3.273 |
| 3 | 2.680 |
| 4 | 2.887 |
| 6 | 3.779 |
| 8 | 4.480 |

Focused comparison at `consumer_work=3`, 50M items, 5 repetitions:

| benchmark | best ns/item |
|---|---:|
| bring_block_array_write_view | 2.534 |
| bring_block_array_copy | 4.176 |
| bring_copy | 4.101 |
| rtrb_push_pop | 4.908 |

Focused comparison at `consumer_work=5`, 50M items, 5 repetitions:

| benchmark | best ns/item |
|---|---:|
| bring_block_array_write_view | 3.149 |
| bring_write_view | 3.161 |
| bring_block_array_copy | 4.077 |
| bring_copy | 4.031 |
| rtrb_push_pop | 5.078 |

Default-work sanity comparison at `consumer_work=0`, 50M items, 5 repetitions:

| benchmark | best ns/item |
|---|---:|
| bring_block_array_write_view | 9.560 |
| bring_block_array_copy | 3.883 |
| bring_copy | 3.830 |
| rtrb_push_pop | 5.027 |

## rtrb Noncopying Chunk View

`rtrb_chunk_view` uses `write_chunk_uninit(1)` and `read_chunk(1)`.

Best `ns/item`, 50M items, 5 repetitions:

| consumer_work | rtrb_chunk_view |
|---:|---:|
| 0 | 22.579 |
| 3 | 19.198 |
| 5 | 17.477 |
| 6 | 17.210 |
| 7 | 16.845 |
| 8 | 16.377 |
| 10 | 6.451 |
| 12 | 7.757 |
| 16 | 10.071 |
| 24 | 20.657 |
| 32 | 23.879 |

Comparison against bring noncopying variants:

| consumer_work | bring_write_view | bring_block_array_write_view | rtrb_chunk_view |
|---:|---:|---:|---:|
| 6 | 3.487 | 3.659 | 17.210 |
| 7 | 4.024 | 4.035 | 16.845 |
| 8 | 4.367 | 4.467 | 16.377 |
| 10 | 5.164 | 5.430 | 6.451 |
| 12 | 6.557 | 6.784 | 7.757 |
| 16 | 8.773 | 8.926 | 10.071 |
| 24 | 13.879 | 14.561 | 20.657 |
| 32 | 21.370 | 21.328 | 23.879 |

## Interpretation

The raw no-work benchmark mostly measures producer/consumer imbalance and
caught-up coherence behavior. The noncopying bring variants become much faster
once the consumer does enough work to avoid hammering the publication boundary.

The block-array variant reaches its best point with lighter reader work. With
heavier reader work, the simpler two-position `bring_write_view` usually
slightly wins, and at very high reader work the consumer delay dominates.

## Two-Position Write Path Notes

Current `bring::spsc_queue::Writer::try_write` generated assembly for
`TestData` and `WRITE_BLOCK_SIZE=4` has:

- Common non-segment write: 20 instructions.
- Every fourth write, when `write_block_pos` is also published: 21 instructions.
- Rare segment-boundary path is inlined before the common write body, so the
  common path branches over it.

The common write path does the following:

- Load `pos`.
- Compare against the reader segment limit.
- Load the state pointer.
- Compute slot offset with `pos & (SIZE - 1)` and `<< 6`.
- Copy the 64-byte `TestData` with two `ymm` loads and two `ymm` stores.
- Increment and store the writer-local position.
- Publish `write_pos`.
- Test the write-block mask and conditionally publish `write_block_pos`.
- Return `true`.

Temporary assembly probes tested these variants:

| variant | result |
|---|---|
| Cached raw publish pointers in the writer | Longer common path; extra pointer loads offset any addressing simplification. |
| Slot pointer cursor in the writer | Longer common path; removes mask/shift but adds pointer update, wrap compare, and cursor store. |
| Source-level branch inversion | Did not improve generated layout; common path still branches or gains extra setup. |
| Cold out-of-line segment transition | Common path gained prologue/epilogue or call-preservation overhead in the probe. |
| Cold out-of-line full slow write | Common path became fallthrough but still gained stack/prologue overhead. |

No tested layout reduced the common write path below the current 20/21
instruction shape. The current codegen is already close to the lower bound for
the present semantics: bounded segment check, slot address calculation, 64-byte
copy, local position update, per-item publish, and every-N block publish.

Potential improvements would require changing the benchmark/API semantics rather
than just shuffling Rust source:

- Use a larger `WRITE_BLOCK_SIZE` to reduce `write_block_pos` publish frequency.
- Drop the per-item `write_pos` publish, which changes latency/visibility.
- Specialize for in-place construction paths, avoiding producer-side source
  copies in workloads that can construct directly into the slot.
- Store a raw state data pointer for smaller encodings, but this is a code-size
  tweak rather than an instruction-count win.
