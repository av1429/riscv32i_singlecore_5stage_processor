# Architecture Overview (BSV)

Status: BSV source compiles cleanly with `bsc -verilog` and `bsc -sim` (zero
warnings, zero rule conflicts). No simulation, workload execution, synthesis,
timing closure, or power measurement has been performed.

The processor is an independent, in-order, single-issue RV32I five-stage core
(`IF / ID / EX / MEM / WB`) implemented in **Bluespec SystemVerilog (BSV)**.
It uses a 32-bit little-endian datapath, 32-bit byte addresses, and
architectural registers `x0` through `x31` (`x0` has no writable state). There
are no optional ISA extensions, caches, predictors, interrupts, CSR file,
privileged execution, speculative data accesses, or multi-cycle memory wait
states.

```mermaid
flowchart LR
    PC[pcQ and IF] --> IM[InstructionMemory]
    IM --> FI[IF/ID]
    FI --> ID[DecodeStage + RegisterFile]
    ID --> DX[ID/EX]
    DX --> EX[EX: Forwarding + ALU + Branch + Exception]
    EX --> XM[EX/MEM]
    XM --> MEM[MemoryStage + LoadStoreUnit + DataMemory]
    MEM --> MW[MEM/WB]
    MW --> RF[RegisterFile writeback]
    RF --> ID
    XM -. nonload bypass .-> EX
    MW -. writeback bypass .-> EX
    EX -. redirect / flush .-> PC
    ID -. load-use stall .-> PC
```

## Module Map

| File | Package / Module | Responsibility |
| --- | --- | --- |
| `bsv/common/DesignParameters.bsv` | `DesignParameters` | Default reset PC, IMEM/DMEM bases and word counts, empty init-file strings, redirect penalty |
| `bsv/common/RV32I_Types.bsv` | `RV32I_Types` | Opcodes, enums (`AluOp`, `ASelect`, `WbSelect`, `BranchType`, `ForwardSel`), pipeline packets (`IfIdPacket`, `IdExPacket`, `ExMemPacket`, `MemWbPacket`), `CoreStatus`, `PerformanceStats`, `memoryMisaligned` |
| `bsv/common/InstructionDecoder.bsv` | `mkInstructionDecoder` | Opcode, register, and function-field extraction |
| `bsv/common/ImmediateGenerator.bsv` | `mkImmediateGenerator` | I/S/B/U/J immediate construction and sign extension |
| `bsv/common/ControlUnit.bsv` | `mkControlUnit` | Legal RV32I decoding, source-use flags, side-effect controls |
| `bsv/common/DecodeStage.bsv` | `mkDecodeStage` | Composes instruction metadata, operands, immediate, and `Control` |
| `bsv/common/RegisterFile.bsv` | `mkRegisterFile` | 31 writable `Reg#(Bit#(32))` entries (`x1..x31`), explicit `WB -> ID` bypass methods |
| `bsv/common/ALU.bsv` | `mkALU` | 32-bit integer ALU |
| `bsv/common/BranchComparator.bsv` | `mkBranchComparator` | Signed and unsigned branch predicates |
| `bsv/common/ForwardingMux.bsv` | `mkForwardingMux` | Captured / `EX/MEM` / `MEM/WB` source selection |
| `bsv/common/LoadStoreUnit.bsv` | `mkLoadStoreUnit` | Word-aligned addresses, byte masks, lane shifting, load sign/zero extension |
| `bsv/common/MemoryStage.bsv` | `mkMemoryStage` | Qualified `MemRequest` and `MemWbPacket` formation |
| `bsv/common/ExceptionUnit.bsv` | `mkExceptionUnit` | Misaligned PC, illegal instruction, `ECALL`/`EBREAK`, misaligned target/data faults |
| `bsv/common/InstructionMemory.bsv` | `mkInstructionMemory` | Parameterized zero-wait `RegFile`-backed instruction memory |
| `bsv/common/DataMemory.bsv` | `mkDataMemory` | Parameterized zero-wait `RegFile`-backed data memory with byte-enabled writes |
| `bsv/common/PerformanceCounters.bsv` | `mkPerformanceCounters` | Nine `UInt#(64)` counters plus `UInt#(2)` refill-window countdown |
| `bsv/common/CoreMonitor.bsv` | `mkCoreMonitor` | Sticky trap record, drained-halt detection, retirement stream, counter wrapper |
| `bsv/pipeline_5stage/PipelineRegisters.bsv` | `mkPipelineRegisters` | Synchronous `IF/ID`, `ID/EX`, `EX/MEM`, `MEM/WB` registers |
| `bsv/pipeline_5stage/ForwardingUnit.bsv` | `mkForwardingUnit` | Bypass priority selector |
| `bsv/pipeline_5stage/HazardDetectionUnit.bsv` | `mkHazardDetectionUnit` | `ID`-vs-`EX` load-use detector |
| `bsv/pipeline_5stage/BranchControl.bsv` | `mkBranchControl` | Branch/jump target and taken evaluation |
| `bsv/pipeline_5stage/RV32I_5StageCore.bsv` | `mkRV32I_5StageCore` | Top core module; exports registered request methods and `step` |
| `bsv/top/RV32I_5StageTop.bsv` | `mkRV32I_5StageTop` | Connects core to example Harvard memories via single rule `rl_step` |

## Interface & Scheduling Design

To guarantee zero combinational loops through external zero-wait memories:

- `imemRequest()`, `imemAddress()`, and `dmemRequest()` read **only registered
  state** (`trapValid`, `pcQ`, and `exMemQ`).
- `step(imemInstruction, dmemReadWord)` advances all pipeline registers,
  `pcQ`, `RegisterFile`, and `CoreMonitor` atomically once per cycle.
- In `mkRV32I_5StageTop`, a single unconditional rule `rl_step` reads both
  memories, schedules the synchronous byte-enabled `dmem.write`, and invokes
  `core.step`. BSC schedules `imemRequest, imemAddress, dmemRequest, status`
  conflict-free with each other and strictly before `step`.

## State, Reset, and External Observation

BSC generates synchronous active-low reset (`RST_N`) and rising-edge clock
(`CLK`) by default. Reset clears `pcQ` to `resetPC`, pipeline registers to zero
(`valid = False`), `x1..x31` to zero, sticky trap metadata, and performance
counters. Reset does **not** clear `InstructionMemory` or `DataMemory`.

`status()` returns a packed `CoreStatus` struct with `always_ready`.
`trapValid` is sticky on the first fault; `halted` additionally waits until
`EX/MEM` and `MEM/WB` are empty. Retirement fields (`retireValid`, `retirePc`,
`retireInstruction`, `retireRdWrite`, `retireRd`, `retireValue`) observe the
`MEM/WB` packet retiring on the upcoming rising edge.
