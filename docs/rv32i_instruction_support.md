# RV32I Instruction Support (BSV)

The table below specifies the decode and datapath behavior implemented in
[ControlUnit.bsv](../bsv/common/ControlUnit.bsv),
[ImmediateGenerator.bsv](../bsv/common/ImmediateGenerator.bsv),
[ALU.bsv](../bsv/common/ALU.bsv), and
[LoadStoreUnit.bsv](../bsv/common/LoadStoreUnit.bsv). It is not an executed
ISA compliance result. Register arithmetic wraps modulo `2^32`, shift amounts
use `operandB[4:0]`, and `IALIGN = 32` (no compressed instructions).

| Instructions | Opcode | `funct3` / `funct7` rules | Operation |
| --- | --- | --- | --- |
| `ADD` / `SUB` | `0110011` | `000` / `0000000` or `0100000` | `rs1 +/- rs2` |
| `SLL` | `0110011` | `001` / `0000000` | Logical left shift |
| `SLT` / `SLTU` | `0110011` | `010` / `011`; `funct7 = 0000000` | Signed / unsigned less-than |
| `XOR` | `0110011` | `100` / `0000000` | Bitwise XOR |
| `SRL` / `SRA` | `0110011` | `101` / `0000000` or `0100000` | Logical / arithmetic right shift |
| `OR` / `AND` | `0110011` | `110` / `111`; `funct7 = 0000000` | Bitwise OR / AND |
| `ADDI` | `0010011` | `000` | `rs1 + signExtend(I imm)` |
| `SLTI` / `SLTIU` | `0010011` | `010` / `011` | Compare vs sign-extended immediate (`SLTIU` compares unsigned) |
| `XORI` / `ORI` / `ANDI` | `0010011` | `100` / `110` / `111` | Bitwise op with sign-extended immediate |
| `SLLI` | `0010011` | `001`; `funct7 = 0000000` | Immediate logical left shift |
| `SRLI` / `SRAI` | `0010011` | `101`; `funct7 = 0000000` or `0100000` | Immediate right shift |
| `LB` / `LH` / `LW` | `0000011` | `000` / `001` / `010` | Signed byte/halfword or word load |
| `LBU` / `LHU` | `0000011` | `100` / `101` | Unsigned byte/halfword load |
| `SB` / `SH` / `SW` | `0100011` | `000` / `001` / `010` | Store low byte / halfword / word |
| `BEQ` / `BNE` | `1100011` | `000` / `001` | Equality / inequality branch |
| `BLT` / `BGE` | `1100011` | `100` / `101` | Signed comparison branch |
| `BLTU` / `BGEU` | `1100011` | `110` / `111` | Unsigned comparison branch |
| `JAL` | `1101111` | J format | `rd = pc + 4`; `target = pc + J imm` |
| `JALR` | `1100111` | `funct3 = 000` | `rd = pc + 4`; `target = (rs1 + I imm) & ~1` |
| `LUI` | `0110111` | U format | `rd = {imm[31:12], 12'b0}` |
| `AUIPC` | `0010111` | U format | `rd = pc + {imm[31:12], 12'b0}` |
| `FENCE` | `0001111` | `funct3 = 000` | Ordering no-op under blocking, strongly ordered memory contract |
| `ECALL` | `1110011` | Exact word `0x0000_0073` | Stop/report environment call, `trapCause = 11` |
| `EBREAK` | `1110011` | Exact word `0x0010_0073` | Stop/report breakpoint, `trapCause = 3` |

R-type encodings check exact `{funct7, funct3}` pairs, so M-extension encodings
trap as illegal. Shift-immediate reserved high bits are checked. Unsupported
load/store/branch `funct3` values, invalid `JALR` `funct3`, `FENCE.I`, other
`SYSTEM` instructions, and unknown opcodes all decode as `illegal = True` and
zero out all side-effect controls via `bubbleControl()`.

## Immediate Formats

| Format | Constructed 32-bit Immediate |
| --- | --- |
| I | `signExtend(instruction[31:20])` |
| S | `signExtend({instruction[31:25], instruction[11:7]})` |
| B | `signExtend({instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0})` |
| U | `{instruction[31:12], 12'b0}` |
| J | `signExtend({instruction[31], instruction[19:12], instruction[20], instruction[30:21], 1'b0})` |

## Hints, Fences, and Environment Behavior

Base encodings with `rd == x0` remain legal; register writes are suppressed
while the instruction still retires. Loads to `x0` still access memory and check
alignment. `FENCE` ignores `fm`, `pred`, `succ`, `rs1`, and `rd` and acts as a
no-op under the single-cycle, strongly ordered, no-outstanding-transaction
memory model. Misaligned halfword/word accesses trap rather than being emulated.
