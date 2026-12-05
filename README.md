# bring-benchmarks

Comparative workloads for Bring's typed queues and variable-length byte buffers.
Both languages use the Bring commit selected by the `deps/bring` submodule.
The optional competitor revisions and build flags are listed in the [input versions](docs/VERSIONS.md).

## C++

```sh
git submodule update --init deps/bring
cmake --preset clang-mold-release -DBUILD_TESTING=OFF
cmake --build --preset clang-mold-release --parallel
build/clang-mold-release/cpp/spsc_probe --items 100000
```

Use `-DBRING_SOURCE_DIR=/path/to/bring` to build against a development checkout.
To build the imported comparisons as well, initialize the `contrib/` submodules
and set `BRING_BUILD_COMPARISONS=ON`. To run the harness and adapter tests,
configure with `BUILD_TESTING=ON`, build, then run `ctest --test-dir build/clang-mold-release`.

`cpp/queues/` and `cpp/buffers/` contain drivers and Python runners grouped
by use case. The `cpp/comparisons/` directory holds external adapters. Keep
the generated `.provenance.json` file beside each comparison binary. The
Python sweep and calibration runners take a private copy of the executable
in that directory and verify it against the manifest before running trials.
Rebuilding the original executable during a sweep is safe. For a read-only
build directory, copy the executable, its manifest and any relative shared
libraries to a writable directory, preserving their relative locations.
The manifest samples source hashes after linking. Build from a stable source
tree when recording which source revision produced a measurement.
Build the MPMC timing and diagnostic targets together when validating a
comparison. The runner records a separate executable hash for each phase.

Both byte calibrators use Linux x86-64 hardware breakpoints and user-mode
retired instruction counters. Run them on the measurement machine with an
unstripped executable. For broadcast byte buffers, use the following commands.

```sh
bench=build/clang-mold-release/cpp/spmc_byte_compare
python3 cpp/buffers/spmc/calibrate_spmc_byte_padding.py --binary "$bench" --cpus 2,4 --output "$bench.calibration.json"
python3 cpp/buffers/spmc/run_spmc_byte_comparison.py --binary "$bench" --cpus 2,4,6 --output results.jsonl
```

The calibration JSON records instruction samples and the padding chosen for
each workload phase. The runner reads it from beside the executable by default.
The broadcast byte probe measures one subscriber. Runs with more subscribers
reuse that one-subscriber schedule.
Historical reports archive these inputs alongside their throughput trials.
To replay an archived schedule, pass its path with `--calibration` and use
the matching executable and libc. [Archived calibration and throughput data](docs/results/2026-11-21-spmc-byte-large-records/README.md)

For SPSC byte buffers, the following compares unpadded and calibrated readers
on 508-byte records (`alias`). Include Aeron and Quill when both were enabled
at build time. The calibrator measures each implementation separately and saves
the number of successful writer+1 observations for each of the 16 trace phases.

```sh
bench=build/clang-mold-release/cpp/spsc_byte_compare
python3 cpp/buffers/spsc/calibrate_spsc_byte_padding.py --binary "$bench" --cpus 2,4 \
  --policies record cached aeron quill --traces alias --output "$bench.calibration.json"
python3 cpp/buffers/spsc/run_spsc_byte_comparison.py --binary "$bench" --writer-cpu 2 --reader-cpu 4 \
  --policies record cached aeron quill --trace alias --reader-padding 0 writer+1 --output spsc-alias.jsonl
```

For typed broadcast, choose `BRING_BENCH_READER_WORK=minimal` to read only
the sequence word or `checksum` to read all eight words. Set
`BRING_BENCH_READER_PADDING=writer+1` to calibrate each reader against that
case's writer before timing. [Typed workload and counter definitions](docs/BROADCAST_HARNESS.md#reader-work-and-instruction-padding)

Use CPU numbers from different physical cores on the measurement machine.
For a pinned probe, pass both `--writer-cpu` and `--reader-cpu` with
`spsc_probe --threaded`. Its output includes each worker's effective CPU mask.

The SPSC queue driver compares banked and two-tier publication. The byte-buffer
driver compares computed and cached segment addresses, with optional Aeron and
Quill baselines. The broadcast byte-buffer driver compares size-weighted and
inline publication with optional Tango. The MPMC driver compares both masked
queues with the repaired block-bounded queue and the Disruptor worker pool.
[Workloads and dependency versions](docs/VERSIONS.md)

## Rust

The Rust SPSC driver compares the banked and two-tier Bring queues with `rtrb`
using 64-byte records. It exercises copied and borrowed reads both across two
pinned Linux threads and on one thread. Separate cases measure construction
of all eight words directly in a Bring slot through `try_emplace` and `rtrb`
publication in chunks of up to 64 records.
Use `--consumer-work N` to give every reader the same number of dependent
arithmetic iterations per record. `--validate` also checks the sequence and
payload of every record in warmup and measurement.

Each trial drains `--warmup` records (default 65,536) before transferring
`--items` on the same queue. Threaded timing runs from the start signal to the
later of the writer’s final publication and the reader’s final delivery, before
joining the reader. Each repetition visits every selected case once in a
shuffled order. `--seed` reproduces that order.
The C++ and Rust drivers share timing boundaries. Their payload generation,
checksums, and retry loops still do different work per item.

```sh
cargo run --locked --release -p bring-benchmarks-rust --bin benchmark_spsc -- --help
python3 rust/run_spsc.py --output /tmp/bring-rust-spsc.json -- \
  --writer-cpu 2 --reader-cpu 4 --warmup 65536 --items 100000 --repetitions 2 --validate
```

The runner records each trial’s repetition and position within the round,
the two Git revisions and dirty flags, source and binary hashes, compiler
version and workload settings in the output JSON.
Use `--bring-source /path/to/bring` before `--` for a local library override.

## Measurements

The [measurement reports](docs/results/README.md) record the workloads and revisions
used for the published numbers. Generate new measurements against the pinned
library or an explicitly selected development checkout.
