# Publication and payload code generation

This report records the October comparison of two-position and banked
publication. OpenROAD layout ran concurrently, so the measurements could
not establish a throughput ranking. The environment record includes the
base Bring commit and local changes used for the experiment.
[Benchmark design](SPSC_PUBLICATION_COMPARISON.md) · [Measurement archive](results/2026-10-08-publication/README.md) · [Recorded environment](results/2026-10-08-publication/work/environment.json)

The results below concern generated code, not measured queue throughput.
Toolchains: GCC 16.2.1 (20260819 Red Hat) and Clang 22.1.8, x86-64,
`-std=c++23 -O3 -DNDEBUG`, without `-march=native` or LTO. The payload is eight
64-bit words. Other targets, compiler versions, and surrounding code can differ.

## Why GCC materializes the generated payload

The synthetic single-item producer creates a local record and copies it into
the queue:

```cpp
const auto value = payload<8>(sequence);
while (!writer.try_write(value)) {}
```

`try_write` uses `memcpy`. In the actual GCC benchmark loop, the compiler stores
eight words to the stack, loads them again with four 16-byte vector loads, and
stores those vectors into queue storage. Clang eliminates that payload
temporary and writes the generated values directly to the ring. Both compilers
inline the queue operation; an out-of-line call is not responsible for the
materialization. This is the producer's temporary, not a queue allocation.

GCC's scalar-replacement pass gives specific diagnostics:

- With the const local: `Encountered a store to a read-only decl.`
- Removing just the local const, retaining `try_write`/`memcpy`:
  `No scalar replacements to be created.`
- With a mutable local and `try_emplace(value)`, the isolated probe reports
  `Will attempt to totally scalarize value` and replaces its fields with scalars.

These are optimization restrictions on valid C++ initialization and copying.
Removing const alone did not fix this case. The byte-copy and typed-copy forms
reach GCC's scalar-replacement pass differently; the latter exposes an aggregate
assignment that this probe can split into individual fields. The
[GCC optimization manual](https://gcc.gnu.org/onlinedocs/gcc/Optimize-Options.html#index-ftree-sra)
describes the pass's role in keeping aggregate values out of memory.
The [actual pass excerpts](results/2026-10-08-publication/assembly/gcc-sra-excerpts.txt)
record what happened here; this is not a universal claim about memcpy.

## API experiments

Each case in `cpp/queues/spsc/spsc_payload_codegen.cpp` is compiled as a separate
translation unit. Early identical-function folding otherwise obscured some
comparisons when equivalent const/mutable variants shared one translation unit.
The probe includes the outer item loop and full-queue retries.

| Case | Producer expression | GCC payload temporary on stack | Clang payload temporary on stack |
|---:|---|---|---|
| 0 | const generated local + `try_write(value)` | Yes | No |
| 1 | mutable generated local + `try_write(value)` | Yes | No |
| 2 | mutable generated local + `try_emplace(value)` | No in this isolated loop | No |
| 3 | explicit eight-field initializer + mutable `try_emplace(value)` | No | No |
| 4 | `try_emplace(sequence)` with a payload constructor | No | No |
| 5 | `produce_batch(1, fill_callback)` writing slot fields | No | No |

Case 5 has GCC stack accesses for saving/restoring callee-saved registers once
per function call; these are not a per-item payload temporary. Counting all
stack references without inspecting their role would give the wrong conclusion.
Cases 2/3 eliminate an existing local through optimization, which remains
context-sensitive. Cases 4/5 express direct destination construction/filling in
the source and do not need elimination of a separate payload object.

The existing API already supports case 4:

```cpp
struct Payload {
    std::uint64_t words[8];
    explicit Payload(std::uint64_t sequence) noexcept {
        for (std::size_t i = 0; i < 8; ++i)
            words[i] = sequence + i;
    }
};

// Constructs Payload(sequence) in the ring, after checking available space.
// No payload construction is performed on the failed-full path.
writer.try_emplace(sequence);
```

A dedicated single-item fill callback would be a reasonable small API addition
for aggregate records that do not naturally have a constructor. The existing
`produce_batch(1, callback)` already expresses it, subject to its trivial default
construction requirement; a dedicated operation could avoid batch bookkeeping.
No new production API was added in this investigation. A typed copy implemented
with `construct_at` is also worth examining for `try_write`, whose current type
constraint already requires a trivial copy constructor, but the const-local
probe demonstrates why that change alone should not be assumed to fix every
caller. Constructor arguments or direct filling are the clearest expression
when the producer generates a new record. Copying an already-existing record
remains a separate, legitimate workload.

Do not treat force-inlining or an rvalue cast as a general solution: these calls
were already inlined, and a trivial move still copies the record's value.
For the next timed series, compare existing-record copies and generated-in-place
records separately, keeping the same API within each publication comparison.

To inspect the same probe against the Bring revision pinned by the current
benchmark checkout, run the following from the root of `bring-bench`.

```sh
git submodule update --init deps/bring
g++ -std=c++23 -O3 -DNDEBUG -DBRING_PAYLOAD_CASE=4 \
  -Ideps/bring/cpp/include -S -masm=intel -fdump-tree-sra-details \
  cpp/queues/spsc/spsc_payload_codegen.cpp -o /tmp/payload-case4.s
```

Repeat cases 0..5 and substitute `clang++` (omitting the GCC dump option).
The October archive contains the [saved assembly](results/2026-10-08-publication/assembly)
and [exact compiler invocations](results/2026-10-08-publication/assembly/payload-commands.json)
for every case.

## Publication-only wrapper comparison

For a successful 64-byte copy with writer capacity already cached, B=4, including
return setup and `ret`, excluding caller instructions:

| Publication | Clang instructions | GCC instructions | Publication stores |
|---|---:|---:|---:|
| One bank / exact position | 20 | 21 | 1 |
| Eight banks | 23 | 23 | 1 |
| Two positions, ordinary item | 22 | 23 | 1 |
| Two positions, completed-block boundary | 23 | 26 | 2 |

These wrappers receive an existing source record; they do not include generating
the benchmark payload above. GCC retains a redundant mask on the completed
boundary and an extra jump to the return path. Clang avoids that mask. Both use
four 16-byte loads and four 16-byte stores for the copy under these flags. Native
ISA selection may change that copy and the instruction counts. Instructions are
not interchangeable with micro-ops, cycles, or throughput.

The reader's cached-prefix path is the same in both queue bodies. On refresh,
the dual candidate adds a completed-prefix check and, if it fails, an exact-load
fallback. Its common reader code subsequently validates the returned position;
the generated coarse-hit path still contains redundant range-validation work.
That is a concrete possible follow-up optimization, distinct from the payload
API issue. No such optimization was mixed into this publication comparison.

## What the layout establishes

With 64-byte lines, publication metadata is 128 bytes for dual versus 512 for
eight banks. The reclamation line, endpoint-private state, and flat payload array
are common. Per-item dual publication adds one store per B accepted items
(1.25 publication stores/item at B=4; 1.0625 at B=16). Its addresses are fixed;
banks require selecting an address but issue one publication store per item.

A completed-prefix hit leaves the exact-position line unobserved by the reader.
The completed-position line is shared and updated less frequently. When the
reader catches up, it can still acquire the actively written exact line. Banks
can separate reader/writer publication lines when their block indices map to
different banks, and can alias again after a bank rotation. These are traffic
models, not measured cache-ownership-transfer counts. This host's c2c limitations
and the background workload prevent attributing observed times to particular
lines. The candidate currently tries coarse publication on every exhausted
prefix; checking it only at selected block boundaries would be a separate
reader-policy experiment.

## Verification of the October working tree

- Production `spsc_queue.hpp` remains identical to commit `2ed31c7`.
- The candidate's endpoint operation bodies match the baseline; publication
  fields, publication methods, geometry, and metadata reporting are the changes.
- Release: 122 queue tests passed. Debug: 124 passed, including borrow checks.
- Address/undefined sanitizers: all 122 release tests passed (leak detection
  disabled for the environment).
- ThreadSanitizer: all 12 threaded transfer cases passed, including small-counter
  rollover and both publication designs.
- All 351 standalone diagnostic matrix transfers passed full payload validation.
- All six payload assembly cases compiled with both GCC and Clang.

The experimental header, benchmark harness, assembly probes, and reproducible
runner are ready for review. The timing-based design choice is deliberately open.
