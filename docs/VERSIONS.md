# Benchmark Inputs

The benchmark repository pins the Bring library as the `deps/bring` submodule.
From the benchmark root, run `git submodule update --init deps/bring`.
Use `git ls-tree HEAD deps/bring` to see the revision selected by the
benchmark commit. Both the C++ and Rust builds use that checkout by default.

## Imported comparisons

The original comparison inputs were fetched on 2026-05-23. The four C++
dependencies are submodules under `contrib/`. Initialize them with
`git submodule update --init -- contrib` and configure with
`-DBRING_BUILD_COMPARISONS=ON` to enable the Google Benchmark targets.
Cargo resolves the Rust dependency from the benchmark workspace's lockfile.

| Dependency | Source | Commit |
| --- | --- | --- |
| Google Benchmark | `https://github.com/google/benchmark.git` | `266b9b6797d25ed97f957c14ea960bf641b3ff94` |
| disruptor4cpp | `https://github.com/alexleemanfui/disruptor4cpp.git` | `2529fda119f5c0ebf397c94caec49856defe4491` |
| Folly | `https://github.com/facebook/folly.git` | `3d5dd8e1edf5e973049df6c92c3c9b61edb7a31b` |
| BBQ | `https://github.com/likewise/BBQ.git` | `940910bd63467eb9c81fa816bcdadf8afa2ae11a` |
| rtrb | `https://crates.io/crates/rtrb` | `0.3.4` |

The scalar and MPMC comparison also uses
[martin-r-georgiev/block-bounded-queue](https://github.com/martin-r-georgiev/block-bounded-queue/tree/38a90ca258df3e924d803f284b4c0d6e944a201d).
The [benchmark instructions](BLOCK_BOUNDED_COMPARISON.md) describe the two ordering
repairs applied to the build copy of that revision.

The 2P/2C worker-pool comparison builds the native work processors from
[Abc-Arbitrage/Disruptor-cpp at `7d5b3c2`](https://github.com/Abc-Arbitrage/Disruptor-cpp/tree/7d5b3c232a2209a3b7cb1d879b50f8aac398ac19).
The broadcast comparison uses the separate `disruptor4cpp` checkout in the table.

## Optional byte-buffer comparisons

The byte-buffer drivers accept external source checkouts through CMake cache
variables. Set the paths for the comparisons you want when running
`cmake --preset clang-mold-release` from the benchmark root.

| Comparison | Source revision | CMake path | Build target |
| --- | --- | --- | --- |
| Aeron C | [1.53.3](https://github.com/aeron-io/aeron/tree/377943bcb8256fa5279fc4e5c6d9f2a076294222) | `BRING_AERON_SOURCE_DIR` | `spsc_byte_compare` |
| Quill | [v13.1.0](https://github.com/odygrd/quill/tree/78c0696c5be589488d882c280796dfa06bdcd492) | `BRING_QUILL_SOURCE_DIR` | `spsc_byte_compare` |
| Firedancer Tango | [v26.10.8](https://github.com/firedancer-io/firedancer/tree/ccf8664261dc8091bc9b97ab1e7a64f91c87d6e2) | `BRING_FIREDANCER_SOURCE_DIR` | `spmc_byte_compare` |

For example, after setting the Aeron and Quill source paths, build
`spsc_byte_compare` and pass `--policies record cached aeron quill` to the
[SPSC runner](../cpp/buffers/spsc/run_spsc_byte_comparison.py). With Firedancer
enabled, pass `--policies adapt128 inline tango` to both the
[SPMC calibration program](../cpp/buffers/spmc/calibrate_spmc_byte_padding.py)
and the [SPMC runner](../cpp/buffers/spmc/run_spmc_byte_comparison.py) for a
writer+1 comparison. The [benchmark README](../README.md) shows the commands
for generating a calibration file for the executable being measured.

## Archived workloads

The November reports give the flags, paths and policy names used in the
combined Bring repository. Run their reproduction commands in a Bring
worktree at `4cd424c`, which retains the byte-buffer experiments. The
earlier fixed-entry broadcast controls are at `93763ed`. For the June Rust
sweep, `2ed31c7` contains the original benchmark case names and Rust queue
ports. The [worktree instructions](../README.md#reproducing-earlier-experiments)
show how to open a historical Bring revision alongside this checkout.
[Aeron and Quill measurements](results/2026-11-20-spsc-byte-external/README.md) · [Tango measurements](results/2026-11-21-spmc-byte-tango/README.md)
