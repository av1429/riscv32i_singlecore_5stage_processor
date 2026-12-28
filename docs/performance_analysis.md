# Performance and Timing Methodology (BSV)

Status: **NOT MEASURED**. BSV compile checks pass with `bsc -verilog` and
`bsc -sim`, but no simulation, workload execution, synthesis, STA, or Fmax
measurement has been performed.

## CPI, IPC, and Elapsed Time

For a matched observation window:

```text
CPI          = total_clock_cycles / instructions_retired
IPC          = instructions_retired / total_clock_cycles
elapsed_time = total_clock_cycles * actual_clock_period
```

Peak steady-state IPC is 1. Count all valid retiring instructions (including
branches, stores, `FENCE`, NOPs, and `rd == x0`); exclude bubbles, wrong-path
instructions, and the trapping instruction itself. A full-program window runs
from the first active edge after reset (`RST_N = 1`) through `status.halted == True`
(after `EX/MEM` and `MEM/WB` drain).

## BSV Counter Definitions (`PerformanceCounters.bsv`)

`status.performance` exposes nine `UInt#(64)` counters (observation hardware,
not architectural CSRs). The refill-window countdown uses a compact `UInt#(2)`
register.

| Field | Increment condition |
| --- | --- |
| `cycles` | Each non-reset rising edge while `!halted` |
| `instructions` | Each valid `WB` retirement |
| `branches` | Retired conditional branch (`branch != BR_NONE`; excludes `JAL`/`JALR`) |
| `loads` | Retired load (`memRead == True`), including `rd == x0` |
| `stores` | Retired store (`memWrite == True`) |
| `stalls` | Effective load-use hold after fault/redirect/stop priority |
| `redirects` | Legal taken branch or `JAL`/`JALR` resolution (excludes traps) |
| `flushedSlots` | Valid `IF/ID` slot plus active fetch slot discarded on a redirect |
| `flushCycles` | Running cycles inside the 2-cycle post-redirect refill countdown |

CSV column mapping for `scripts/performance_analysis.py`:
`instructions -> instructions_retired`, `branches -> branch_instructions`,
`loads -> load_instructions`, `stores -> store_instructions`,
`stalls -> stall_cycles`, `redirects -> redirect_events`,
`flushCycles -> flush_cycles`, `flushedSlots -> flushed_slots`.

## Analytical Pipeline Estimate

Ignoring overlap and short-window terminal effects:

```text
CPI ~= 1 + f_adjacent_load_use * 1 + f_redirect * 2 + (4 / retired_instructions)
```

Actual workload CPI requires simulation measurements.

## Timing Methodology (BSC-Generated Verilog)

1. Generate Verilog with `make verilog` (`build/verilog/mkRV32I_5StageTop.v` and
   `mkRV32I_5StageCore.v`).
2. Supply actual target clock/I/O values to
   [constraints/clock_constraints.sdc](../constraints/clock_constraints.sdc)
   (port names are `CLK` and synchronous active-low `RST_N`).
3. Measure `Fmax_MHz = 1000 / Tmin_ns` only from a closed STA minimum feasible
   period, keeping internal pipeline paths separate from external memory I/O
   budgets.
4. Likely timing candidates include `EX` bypass + ALU + branch/target paths,
   `ID` decode + `RegisterFile` read, and combinational `RegFile` memory reads
   in `IF`/`MEM`.
