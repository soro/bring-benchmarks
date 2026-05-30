# bring-benchmarks

Comparative benchmarks for `bring`.

This repository keeps third-party comparison code out of the core library checkout. Benchmark
subjects are pinned as submodules under `contrib/`, while the `bring` source checkout is supplied
by path.

## Layout

- `cpp/`: C++ Google Benchmark targets for `bring` and C++ comparison queues.
- `rust/`: Rust benchmark binaries for the Rust `bring` crate and Rust comparison queues.
- `contrib/`: pinned third-party source inputs used by the benchmark suite.

## Dependencies

Fetch the pinned benchmark dependencies:

```sh
git submodule update --init --recursive
```

The current setup includes:

- `contrib/benchmark`: Google Benchmark
- `contrib/disruptor4cpp`: disruptor4cpp comparison target
- `contrib/folly`: Folly source used for `folly::ProducerConsumerQueue`
- `contrib/bbq`: BBQ SPSC retry-new comparison target

The Rust benchmark uses Cargo dependencies:

- `rtrb`: realtime-safe wait-free SPSC ring buffer comparison target

## C++ Build

From this repository, with a sibling `../bring` checkout:

```sh
cmake --preset clang-mold-release
cmake --build --preset clang-mold-release --parallel
```

Use a different `bring` checkout with:

```sh
cmake --preset clang-mold-release -DBRING_SOURCE_DIR=/path/to/bring
```

The Folly SPSC benchmark first uses an installed CMake Folly package when one is available. If no
package is found, it falls back to the fetched Folly headers with `FOLLY_NO_CONFIG=1`, which is
enough for `folly::ProducerConsumerQueue`. The same executable also includes the BBQ SPSC benchmark
when `contrib/bbq` is available.

## C++ Run

```sh
./build/clang-mold-release/cpp/benchmarks/benchmark_optimized_broadcast_queue_2
./build/clang-mold-release/cpp/benchmarks/benchmark_folly_spsc_queue
./build/clang-mold-release/cpp/benchmarks/benchmark_disruptor
```

## Rust Run

The Rust SPSC benchmark pins a writer thread to core 0 and a reader thread to core 2, uses a pause
instruction in wait loops, and transfers the same 64-byte `TestData` payload shape as the C++
benchmarks.

```sh
cargo run --release -p bring-benchmarks-rust --bin benchmark_spsc -- --items 50000000 --repetitions 5
```

For a quick correctness-oriented run:

```sh
cargo run --release -p bring-benchmarks-rust --bin benchmark_spsc -- --items 1000000 --repetitions 1 --validate
```
