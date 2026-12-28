# Five-Stage BSV Architecture

```mermaid
flowchart LR
    IF[IF: pcQ and imem.read] --> FI[IF/ID]
    FI --> ID[ID: DecodeStage and RegisterFile]
    ID --> DX[ID/EX]
    DX --> EX[EX: Bypass + ALU + Branch + Exception]
    EX --> XM[EX/MEM]
    XM --> MEM[MEM: MemoryStage and dmem]
    MEM --> MW[MEM/WB]
    MW --> WB[WB: RegisterFile write + CoreMonitor]
    XM -. nonload .-> EX
    MW -. all writing results .-> EX
```

## Stage Responsibilities

- **IF:** `imemRequest()` and `imemAddress()` drive `InstructionMemory` from
  registered `trapValid` and `pcQ`. `IfIdPacket` captures `pcQ` and the fetched
  instruction.
- **ID:** `DecodeStage` extracts instruction fields, builds the sign-extended
  immediate, and decodes `Control`. `RegisterFile` supplies `rs1`/`rs2` with
  explicit combinational `WB -> ID` bypass (`readRs1Bypass` / `readRs2Bypass`).
- **EX:** `ForwardingUnit` and `ForwardingMux` select the newest operands.
  `ALU` computes the 32-bit result (or effective address). `BranchControl`
  evaluates branch conditions and jump targets (`JALR` clears bit 0).
  `ExceptionUnit` detects all implemented faults before `MEM`.
- **MEM:** `MemoryStage` and `LoadStoreUnit` format word-aligned addresses, byte
  masks, write data, and sign/zero-extended load values. `DataMemory` returns
  reads combinationally and commits byte-enabled writes on the rising edge.
- **WB:** Valid writing instructions update `RegisterFile` (except `rd == 0`).
  `CoreMonitor` observes retirement and updates the nine `UInt#(64)` counters.

## Pipeline Register Contents

Packed types are defined in [RV32I_Types.bsv](../bsv/common/RV32I_Types.bsv)
and stored in [PipelineRegisters.bsv](../bsv/pipeline_5stage/PipelineRegisters.bsv).

| Register / Type | Contents | Source-declared width |
| --- | --- | --- |
| `IF/ID` / `IfIdPacket` | `valid`, `pc`, `instruction` | 65 bits |
| `ID/EX` / `IdExPacket` | `valid`, `pc`, `instruction`, `rs1`/`rs2`/`rd`, `rs1Value`, `rs2Value`, `immediate`, `control` | 202 bits |
| `EX/MEM` / `ExMemPacket` | `valid`, `pc`, `instruction`, `rd`, `result`, `storeValue`, `control` | 160 bits |
| `MEM/WB` / `MemWbPacket` | `valid`, `pc`, `instruction`, `rd`, `value`, `control` | 128 bits |

`Control` is 26 packed bits. Source-declared pipeline storage totals **555 bits**
prior to BSC/synthesis optimization (not a measured mapped flip-flop count).

`EX` selects `pc + 4` for `JAL`/`JALR` before `EX/MEM`, so `EX/MEM -> EX`
forwarding carries link addresses directly. For loads/stores, `result` carries
the byte effective address until `MEM` aligns it.

## Analytical Pipeline Timing

The tables below are analytical schedules, not simulation traces.

| Independent instructions | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `I0` | IF | ID | EX | MEM | WB | — | — |
| `I1` | — | IF | ID | EX | MEM | WB | — |
| `I2` | — | — | IF | ID | EX | MEM | WB |

| Adjacent load-use | 1 | 2 | 3 | 4 | 5 | 6 | 7 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `lw x5, 0(x1)` | IF | ID | EX | MEM | WB | — | — |
| `add x6, x5, x2` | — | IF | ID hold | ID | EX (via WB) | MEM | WB |
| bubble | — | — | — | bubble | — | — | — |

On a load-use hazard, `pcQ` and `IF/ID` hold for one cycle and `ID/EX` receives
a bubble (`valid = False`). On the following cycle the load is in `MEM/WB` and
forwards its extended result to `EX`.

A taken branch/jump resolved in `EX` flushes `IF/ID` and discards the active
fetch slot, producing a nominal **2-cycle** taken penalty. Not-taken branches
incur zero control penalty.

## Generated BSC Schedule

Running `make check-bsv` emits schedules under `build/info/`:

- `mkRV32I_5StageCore`: all read methods (`imemRequest`, `imemAddress`,
  `dmemRequest`, `status`) are mutually conflict-free, always ready (`True`),
  and sequenced strictly before `step`.
- `mkRV32I_5StageTop`: single rule `top_rl_step` with predicate `True` and no
  blocking rules; logical execution order is `status, top_rl_step`.
