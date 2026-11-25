# Scalar publication in the four-queue benchmark

All three Bring readers execute the same cached-success instruction sequence for each measured workload. Computing the bank on refill adds two instructions to a checksum read that acquires from coarse. The fully banked writer spends two additional instructions on an ordinary successful write. The global-fine writer pays its additional instruction only at a coarse checkpoint.

## Instructions per executed path

The x86-64 counts include the client’s payload work and loop control. Each success row follows one complete iteration. The failed-read row follows one ordinary retry with the existing watchdog. Segment handoffs, BBQ block advances and occasional clock checks execute different paths. [Reader workloads](../../../tools/campaign/useful_reader/useful_reader.cpp) · [Four queue types](../../../tools/campaign/banked_broadcast/banked_broadcast.cpp)

| Compiled path | Two-tier baseline | Banked coarse, global fine | Fully banked pairs | likewise/BBQ |
| --- | ---: | ---: | ---: | ---: |
| Writer, ordinary success | 22 | 22 | 24 | 22 |
| Writer, publication checkpoint | 24 | 25 | 27 | — |
| Reader, sequence word with available data | 13 | 13 | 13 | 24 |
| Reader, eight-word checksum with available data | 19 | 19 | 19 | 30 |
| Reader, checksum and four digest rounds with available data | 28 | 28 | 28 | 38 |
| Reader, checksum and eight digest rounds with available data | 36 | 36 | 36 | 46 |
| Reader, checksum delivered after coarse acquire | 40 | 42 | 42 | — |
| Reader, checksum delivered after fine fallback | 44 | 46 | 47 | — |
| Reader, ordinary empty retry with native checksum | 23 | 25 | 26 | 19 |

The Bring available-data rows consume a previously acquired range. BBQ’s available-data rows are inside its current 64-record block, where it checks producer and consumer positions for each item. Its 19-instruction retry also stays within a block. The Bring checkpoint occurs once per eight scalar publications. Excluding segment transitions and retries, the eight-write average is therefore 22.25 instructions for two-tier, 22.375 for banked coarse and 24.375 for banked pairs. The table gives executed instruction counts. The time spent waiting for a publication or cache line can vary across runs.

## Where the address calculation lands

Eight banks of width 16 on 64-byte lines give a coarse byte offset of `(position & 0x70) * 4`. In the native checksum reader the initial position-versus-limit branch bypasses the entire refill path while data remains. On refill both banked readers copy the position, mask it with `0x70`, and acquire the coarse end using an indexed load. They test the observed range before touching fine. For global fine the fallback is a load at the fixed offset 512. For fully banked pairs Clang reuses the masked index in one `lea`, then loads fine at offset 512 from the selected coarse address. Each acquisition is an ordinary x86 load. Neither cached-success path keeps a bank pointer in the endpoint.

The scalar writer publishes the initialized payload by storing fine once. Only a crossed coarse boundary adds the second publication store. Banked coarse with global fine computes the mask inside that boundary branch. Fully banked pairs keeps the end and bank-selecting position in separate registers and reuses the same masked index for both stores. Neither path contains a loop over banks. On entry to a new reclamation segment all three writers check the successor pin and follow the same admission/closure protocol.

## Executable and comparison control

Clang 22.1.8 built the measured executable for `znver3`, SHA-256 `ee0401c142255fc0f907e06146fdcc0f494cc9288c74c927d8a5cbc33780aa14`. In the baseline and BBQ controls, the ordinary success paths of the writers and all measured reader shapes retain the instruction mnemonics and register operands of the previous useful-reader executable. The ordinary failed-reader paths also match after accounting for relocated branch destinations. The executable layout and runtime interleaving can still affect throughput. [Previous compiled reader paths](../2026-11-24-useful-reader/assembly.md)

| Function entry | Two-tier | Banked coarse | Fully banked pairs | likewise/BBQ |
| --- | --- | --- | --- | --- |
| Native writer | `0x21ae70` | `0x227270` | `0x232a10` | `0x23d170` |
| Native checksum reader | `0x219660` | `0x226200` | `0x231850` | `0x23c720` |

For example, the native fully banked checksum reader returns to its cached loop at `0x2318a0`. The refill’s coarse load is at `0x23190e` and its conditional fine load at `0x231922`.

```sh
objdump -d -M intel --no-show-raw-insn --start-address=0x2318a0 --stop-address=0x231934 banked_broadcast
```
