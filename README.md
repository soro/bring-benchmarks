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

## Rust

```sh
cargo run --locked --release -p bring-benchmarks-rust --bin benchmark_spsc -- --items 100000 --repetitions 1 --validate
```

## Reproducing earlier experiments

[Measurements](docs/results/) and [the June Rust workload](docs/SPSC_CONSUMER_WORK_RESULTS.md)
retain their original inputs. Execute archived scripts from the Bring revision
specified by their report. For the November byte-buffer experiments:

```sh
git -C deps/bring worktree add --detach /tmp/bring-byte-experiments 4cd424c
cd /tmp/bring-byte-experiments
```

Bring commit `93763ed` preserves the earlier fixed-size queue experiments.
