# Modular RV32I Single-Core Five-Stage Processor (BSV)

This repository contains a modular, in-order, single-issue **RV32I five-stage
processor** written in **Bluespec SystemVerilog (BSV)**, complete with example
zero-wait Harvard memories, workload assembly sources, Python counter-analysis
tooling, constraints/configuration, and architecture documentation.

**Status: BSV source files compile cleanly with `bsc` (`-verilog` and `-sim`)
with zero warnings and zero rule-scheduling conflicts. No functional simulation,
workload execution, automated ISA compliance tests, synthesis, place/route,
STA timing closure, or power analysis have been performed. No measured results
are claimed.**

## Architecture Summary

| Feature | Implementation |
| --- | --- |
| Core module | `mkRV32I_5StageCore` (`mkRV32I_5StageCoreParam`) |
| Memory-backed top | `mkRV32I_5StageTop` (`mkRV32I_5StageTopParam`) |
| Pipeline stages | `IF` / `ID` / `EX` / `MEM` / `WB` |
| Datapath & address width | 32 bits, little endian, `x0` hardwired to zero |
| Nominal taken branch/jump penalty | 2 cycles |
| Adjacent load-use stall | 1 bubble |
| Adjacent ALU data-hazard stall | 0 cycles (forwarding from `EX/MEM` and `MEM/WB`) |
| Reset | Synchronous active-low (`RST_N`), clears core state and `x1..x31` |
| Default memories | 4 KiB IMEM @ `0x0000_0000`, 4 KiB DMEM @ `0x0001_0000` (zero-wait `RegFile`) |

Implemented RV32I instructions:
`ADD`, `SUB`, `SLL`, `SLT`, `SLTU`, `XOR`, `SRL`, `SRA`, `OR`, `AND`;
`ADDI`, `SLTI`, `SLTIU`, `XORI`, `ORI`, `ANDI`, `SLLI`, `SRLI`, `SRAI`;
`LB`, `LH`, `LW`, `LBU`, `LHU`; `SB`, `SH`, `SW`;
`BEQ`, `BNE`, `BLT`, `BGE`, `BLTU`, `BGEU`; `JAL`, `JALR`, `LUI`, `AUIPC`;
and base `FENCE`, `ECALL`, and `EBREAK` under the documented stop-and-report
environment contract. Natural-alignment violations trap.

## Project Layout

```text
bsv/
  common/                 Shared BSV packages and modules: DesignParameters,
                          RV32I_Types, ALU, BranchComparator, InstructionDecoder,
                          ImmediateGenerator, ControlUnit, DecodeStage,
                          RegisterFile, ForwardingMux, LoadStoreUnit,
                          MemoryStage, ExceptionUnit, InstructionMemory,
                          DataMemory, PerformanceCounters, CoreMonitor
  pipeline_5stage/        PipelineRegisters, ForwardingUnit, HazardDetectionUnit,
                          BranchControl, RV32I_5StageCore
  top/                    RV32I_5StageTop (memory-backed integration top)
config/bsc_flags.mk       Shared BSC search paths, build dirs, and compiler flags
Makefile                  Targets: check-bsv, verilog, sim-build, workloads, sim-run, clean
constraints/              User-valued SDC template (CLK / RST_N); no fabricated target
workloads/                Arithmetic, branch, memory, mixed, and dependency .S sources
                          plus linker.ld and image-preparation notes
scripts/                  Standard-library Python counter-analysis script
reports/                  Empty Markdown/CSV templates (NOT MEASURED)
docs/                     BSV architecture, hazard, branch, memory, and methodology docs
```

## Build & Compile Check (BSC)

Requires the Bluespec Compiler (`bsc`) on `PATH`:

```bash
make check-bsv   # Runs bsc -verilog for mkRV32I_5StageTop and links the Bluesim testbench
make verilog     # Generates Verilog under build/verilog/
make sim-build   # Compiles/elaborates into build/bdir/ and links build/sim/rv32i_tb
make workloads   # Assembles workloads & edge tests into build/workloads/*/imem.hex, dmem.hex
make sim-run     # Builds workloads + TB, runs Bluesim verification, runs performance_analysis.py
make clean       # Removes build/ and generated artifacts
```

`config/bsc_flags.mk` configures `-p +:bsv/common:bsv/pipeline_5stage:bsv/top`
along with `-show-schedule -aggressive-conditions`. Parameters (reset PC, memory
bases/sizes, and optional hex init files) are defined in
[DesignParameters.bsv](bsv/common/DesignParameters.bsv) and can be overridden
via `mkRV32I_5StageTopParam` / `mkRV32I_5StageCoreParam`.

`mkRV32I_5StageCore` separates registered request methods (`imemRequest`,
`imemAddress`, `dmemRequest`) from the single-cycle `step(imemInstruction, dmemReadWord)`
action method so memory reads never create combinational loops. `mkRV32I_5StageTop`
drives all pipeline and memory interactions inside one conflict-free rule
(`rl_step`).

## Forwarding, Stalls, and Branches

- `ForwardingUnit` bypasses non-load `EX/MEM` results (`FWD_MEM`) and final
  `MEM/WB` values (`FWD_WB`) into both `EX` register sources. Nearest matching
  writing producer wins; `x0`, bubbles, and non-writing instructions are
  excluded. Matching `MEM` loads block older stale `WB` definitions.
- `RegisterFile` provides explicit combinational `WB -> ID` write-through via
  `readRs1Bypass` / `readRs2Bypass`, avoiding edge-ordering assumptions.
- `HazardDetectionUnit` detects adjacent load-use hazards between `ID` and `EX`,
  holds `pcQ` and `IF/ID`, inserts one bubble into `ID/EX`, and lets older
  stages advance.
- Taken branches and jumps resolve in `EX`, flush `IF/ID` and the active fetch
  slot, and redirect `pcQ`. Priority is strictly:
  `reset > fault/sticky stop > redirect > load-use stall > normal advance`.
- Faults suppress the faulting instruction's `EX/MEM` transfer and flush younger
  slots while older `MEM`/`WB` instructions drain before `status.halted` asserts.

## Workloads & Analysis

Five RV32I assembly programs (`workloads/arithmetic`, `branch`, `memory`,
`mixed`, `dependency`) end with `ECALL` (`trapCause = 11`, followed by
`halted = True` after drain). No pre-assembled hex images or execution results
are included.

`scripts/performance_analysis.py` reads completed counter CSVs copied from
`reports/measurements_template.csv` and computes CPI, IPC, instruction-class
frequencies, and elapsed time (when an actual clock period is supplied).

## Documentation

- [Architecture overview](docs/architecture_overview.md)
- [RV32I instruction support](docs/rv32i_instruction_support.md)
- [Five-stage BSV architecture](docs/five_stage_architecture.md)
- [Forwarding and hazards](docs/forwarding_and_hazards.md)
- [Branch and jump handling](docs/branch_handling.md)
- [Memory and environment contract](docs/memory_and_environment.md)
- [Performance and timing methodology](docs/performance_analysis.md)
- [Area and power methodology](docs/area_power_analysis.md)

## Known Boundaries

This is a standalone RV32I base-integer processor with a stop-and-report
execution environment: no CSR file, privilege modes, trap handler, `MRET`,
interrupts, caches, `FENCE.I`, compressed (`RVC`) instructions, or memory
wait-state/backpressure handshake. Misaligned accesses trap rather than being
emulated. Out-of-range memory behavior is wrapper behavior, not protection
hardware.

## Future Work

- Build a Bluesim / generated-Verilog testbench with self-checking RV32I tests,
  retirement-trace checking, and automated workload execution.
- Add memory wait-state/backpressure support (`Get`/`Put` or ready/valid
  handshakes) and synchronous-read SRAM/BRAM adapters.
- Expand `workloads/memory/memory.S` to exercise byte lanes 1, 2, and 3.
- Explore deeper pipeline partitioning (such as a 6-stage split-execute variant)
  once baseline 5-stage simulation and STA numbers are measured.
