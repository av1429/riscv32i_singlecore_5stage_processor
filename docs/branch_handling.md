# Branch and Jump Handling (BSV)

The fetch policy is sequential `pcQ + 4` (static not-taken). There is no branch
predictor, BTB, delay slot, or early `ID` resolution. All control transfers
resolve in `EX` inside [BranchControl.bsv](../bsv/pipeline_5stage/BranchControl.bsv),
using the instruction's recorded `pc` rather than the current fetch `pcQ`.

| Instruction | Condition | Target | Link (`rd`) |
| --- | --- | --- | --- |
| `BEQ` / `BNE` | forwarded `==` / `!=` | `pc + signExtend(B imm)` | None |
| `BLT` / `BGE` | signed 32-bit `<` / `>=` | `pc + signExtend(B imm)` | None |
| `BLTU` / `BGEU` | unsigned 32-bit `<` / `>=` | `pc + signExtend(B imm)` | None |
| `JAL` | Always taken | `pc + signExtend(J imm)` | `pc + 4` |
| `JALR` | Always taken | `(forwarded rs1 + signExtend(I imm)) & 32'hFFFF_FFFE` | `pc + 4` |

A taken control transfer redirects **only when `!exc.fault`**. `JALR` clears
target bit 0 before alignment checking; bit 1 set still traps as misaligned
instruction address (`cause = 0`). Faulting jumps do not write `rd` or retire.
Not-taken conditional branches never trap on their unused target.

## Redirect Schedule (Analytical)

| Slot | Cycle 1 | Cycle 2 | Cycle 3 | Cycle 4 | Cycle 5 | Cycle 6 |
| --- | --- | --- | --- | --- | --- | --- |
| Branch / jump | IF | ID | EX resolves | MEM | WB | — |
| Wrong path 0 | — | IF | ID killed | — | — | — |
| Wrong path 1 | — | — | IF discarded | — | — | — |
| Target | — | — | — | IF | ID | EX |

At the edge ending cycle 3, `pcQ` loads `br.target`, `IF/ID` and `ID/EX` are
flushed to bubbles, and the branch/jump advances to `EX/MEM`. Nominal taken
penalty is **2 cycles**; not-taken penalty is **0 cycles**.

## Dependencies and Precise Cancellation

- Branch comparisons and `JALR` base address use forwarded `rs1`/`rs2` values.
- Adjacent ALU-to-branch/`JALR` resolves via `EX/MEM` bypass with zero stalls.
- Adjacent load-to-branch/`JALR` incurs one bubble via `HazardDetectionUnit`.
- An older redirect overrides a younger load-use stall and discards it.
- Wrong-path illegal instructions, `ECALL`/`EBREAK`, and stores cannot fault or
  reach `MEM` because exceptions resolve only in `EX` and younger slots are
  flushed before reaching `EX`/`MEM`.
- Faults outrank redirects: a misaligned taken target stops and records the
  trap rather than redirecting `pcQ`. Older `MEM`/`WB` work drains normally
  before `status.halted` asserts.
