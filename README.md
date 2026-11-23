# bring-bench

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
the generated provenance file beside each comparison binary. The runners
record which benchmark and library sources produced the binary. Generate a
fresh writer+1 calibration for the compiled executable and its machine before
requesting matched SPMC reader work.

```sh
bench=build/clang-mold-release/cpp/spmc_byte_compare
python3 cpp/buffers/spmc/calibrate_spmc_byte_padding.py --binary "$bench" --cpus 2,4 --output "$bench.calibration.json"
python3 cpp/buffers/spmc/run_spmc_byte_comparison.py --binary "$bench" --cpus 2,4,6 --output results.jsonl
```

Use CPU numbers from different physical cores on the measurement machine.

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
through `try_push_with` and `rtrb` publication in chunks of up to 64 records.
Use `--consumer-work N` to give every reader the same number of dependent
arithmetic iterations per record. `--validate` also checks the sequence and
payload of every record in the timed loop.

```sh
cargo run --locked --release -p bring-benchmarks-rust --bin benchmark_spsc -- --help
python3 rust/run_spsc.py --output /tmp/bring-rust-spsc.json -- \
  --writer-cpu 2 --reader-cpu 4 --items 100000 --repetitions 1 --validate
```

The runner records every trial, the two Git revisions and dirty flags, source
and binary hashes, compiler version and workload settings in the output JSON.
Use `--bring-source /path/to/bring` before `--` for a local library override.

## Measurements

The [measurement reports](docs/results/README.md) record the workloads and revisions
used for the published numbers. Generate new measurements against the pinned
library or an explicitly selected development checkout.
