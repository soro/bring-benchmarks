# Benchmark Inputs

Original comparison inputs were fetched on 2026-05-23.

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

The SPSC byte-ring comparison uses Aeron 1.53.3 (`377943b`) and Quill v13.1.0
(`78c0696`). The [results and build instructions](results/2026-11-20-spsc-byte-external/README.md)
identify the exact source revisions and benchmark configuration.

The SPMC byte-ring comparison uses the native mcache, compact dcache, fseq and
fctl components from [Firedancer v26.10.8](https://github.com/firedancer-io/firedancer/tree/ccf8664261dc8091bc9b97ab1e7a64f91c87d6e2/src/tango).
See the [benchmark configuration and results](results/2026-11-21-spmc-byte-tango/README.md).
