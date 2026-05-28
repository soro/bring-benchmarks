# bring-benchmarks

Comparative benchmarks for `bring`.

This repository keeps third-party comparison code out of the core library checkout. Benchmark
subjects are pinned as submodules under `contrib/`, while the `bring` source checkout is supplied
by path.

## Dependencies

Fetch the pinned benchmark dependencies:

```sh
git submodule update --init --recursive
```

The current setup includes:

- `contrib/benchmark`: Google Benchmark
- `contrib/disruptor4cpp`: disruptor4cpp comparison target
- `contrib/folly`: Folly source used for `folly::ProducerConsumerQueue`

## Build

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
enough for `folly::ProducerConsumerQueue`.

## Run

```sh
./build/clang-mold-release/benchmarks/benchmark_optimized_broadcast_queue_2
./build/clang-mold-release/benchmarks/benchmark_folly_spsc_queue
./build/clang-mold-release/benchmarks/benchmark_disruptor
```
