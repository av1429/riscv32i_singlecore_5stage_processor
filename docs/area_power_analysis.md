# Area and Power Methodology (BSV)

All physical area and power metrics are **NOT MEASURED**. Meaningful numbers
require a fixed technology library, PVT corner, constraints, synthesis/PnR flow,
memory implementation, and switching-activity window applied to the
BSC-generated Verilog (`make verilog` -> `build/verilog/mkRV32I_5StageTop.v`).

## Area Metrics and Scope

Record total cell area, sequential cell area, combinational cell area, mapped
register bits, mapped pipeline register bits, and memory macro area separately.
State explicitly whether the scope is core-only (`mkRV32I_5StageCore`) or
memory-backed top (`mkRV32I_5StageTop`), and whether `CoreMonitor` /
`PerformanceCounters` are included. Do not double-count hard macros inside cell
area.

## Analytical Source Storage (Pre-Optimization)

| Item | Source Declaration | Notes |
| --- | --- | --- |
| Architectural registers (`x1..x31`) | `31 x 32` bits | `Vector#(31, Reg#(Bit#(32)))`; `x0` has no state |
| Program counter (`pcQ`) | 32 bits | Reset to `resetPC` |
| `IF/ID` (`IfIdPacket`) | 65 bits | Packed struct width |
| `ID/EX` (`IdExPacket`) | 202 bits | Packed struct width |
| `EX/MEM` (`ExMemPacket`) | 160 bits | Packed struct width |
| `MEM/WB` (`MemWbPacket`) | 128 bits | Packed struct width |
| Pipeline packet total | 555 bits | Pre-optimization packed width, not mapped FF count |
| Performance counters | `9 x 64` bits + `2` bits | Nine `UInt#(64)` counters + `UInt#(2)` refill countdown |
| Trap record | `1 + 3 x 32` bits | Sticky external fault metadata |
| Example memories | `32 x IMEM_WORDS` / `32 x DMEM_WORDS` bits | Logical `RegFile` capacities (4 KiB each by default) |

Synthesis may prune unused fields/controls and remap asynchronous-read
`RegFile` arrays very differently from SRAM macros.

## Power Metrics

Report dynamic power (including clock), leakage/static power, and clock power
(a subset of dynamic — do not add twice) with units, voltage, frequency,
temperature, and activity source. Energy per retired instruction:

```text
E_per_instruction = (Pdynamic + Pleakage) * elapsed_time / instructions_retired
```

With power in `mW` and time in `ns`, the numerator is in `pJ`. Distinguish
trace-based switching activity (VCD/SAIF from Bluesim or gate-level simulation)
from vectorless estimates. Note that BSC emits register enable conditions from
rule updates, not technology-specific clock gating.
