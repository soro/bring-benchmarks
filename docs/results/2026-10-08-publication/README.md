# Contended exploratory measurements — 2026-10-08

The user reported concurrent OpenROAD circuit layout work during these runs.
**Do not use the timings, cycles, or timing ratios to rank the publication designs.**
CPU affinity did not isolate the experiment from shared-cache, memory-bandwidth,
or package-power effects. Retained data is useful for checking the harness and
planning later measurements under controlled conditions.

- `work`: initial independent endpoint-work matrix, 20M items, five repetitions.
- `matrix`: broader payload/capacity/API/burst/same-thread screening, 5M items,
  three repetitions. Most of these intervals are deliberately short screening runs.
- `clang-reversed`, `clang-other-cores`, `gcc`: focused 50M-item checks,
  five repetitions, also affected by the known background workload.
- `smt`: shared-core check, 50M items, three repetitions.
- `validation`: 351 short all-word-validation/retry-diagnostic transfers;
  all passed. These timings intentionally include validation overhead.
- `perf`: same-thread process-scoped instruction profiles, three repeats of
  50M items. Dynamic instruction counts include the harness, warmup, and startup;
  cycle/time results have the same interference limitation as the other runs.

Each timing and validation run has an environment record and gzip-compressed
raw JSON lines with the exact per-trial commands. Commit `01d606f` also
contains the derived CSV summaries and paired timing ratios. There are
1,908 primary timing trials, plus 351 validation trials. Every transfer passed
its checksum check; aggregate checksums do not prove ordering. Ordering and all
payload words are checked in the validation executable and the correctness suite.

The driver gained focused work-pair selection after the initial matrix; hashes
record the versions actually used. Per-trial commands preserve the exact cases.
GCC was compiled directly with `-std=c++23 -O3 -DNDEBUG -Wall -Wextra -Wpedantic`,
`-Icpp/implementations/include`, and `-pthread`. Clang's CMake cache is recorded.
Neither build used `-march=native` or LTO.

Assembly and compiler-pass evidence is in the neighboring `assembly` directory
and [the findings](../../SPSC_PUBLICATION_ASSEMBLY.md). No timing-based default
change is justified by this bundle.
