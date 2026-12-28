# Area, Timing, and Power (BSV 5-Stage) — NOT MEASURED

| Mandatory provenance | Value |
| --- | --- |
| Architecture / BSV revision / top (`mkRV32I_5StageTop` or `mkRV32I_5StageCore`) | TBD |
| BSC version and compilation flags | TBD |
| Technology library and version | TBD |
| PVT, timing corner, derates | TBD |
| Synthesis / placement / STA / power tools and versions | TBD |
| SDC revision (`CLK` / `RST_N`), I/O delays, loads, clock uncertainty | TBD |
| Counter/monitor inclusion (`CoreMonitor`, `PerformanceCounters`) | TBD |
| Memory mapping / macro dimensions / area accounting | TBD |
| Pre-clock-tree or post-clock-tree stage | TBD |
| Switching activity source, workload, window, coverage | TBD |
| Source report paths | TBD |

| Metric | Result | Unit |
| --- | --- | --- |
| Critical data-path delay | NOT MEASURED | ns; identify launch/capture and path type |
| Minimum feasible clock period | NOT MEASURED | ns including setup, clock, and uncertainty |
| Fmax | NOT MEASURED | `MHz = 1000 / minimum_period_ns` |
| Analyzed clock period | NOT MEASURED | ns |
| Worst setup slack / worst hold slack | NOT MEASURED | ns / ns |
| Total / sequential / combinational cell area | NOT MEASURED | um^2 each |
| Memory macro area, with inclusion rule | NOT MEASURED | um^2 |
| Mapped registers / pipeline register bits | NOT MEASURED | bits |
| Dynamic power including clock | NOT MEASURED | mW |
| Leakage power | NOT MEASURED | mW |
| Clock power subset of dynamic | NOT MEASURED | mW |
| Energy per retired instruction | NOT MEASURED | `total_power * elapsed_time / instructions` |

Report source-declared pipeline widths (555 bits pre-optimization) separately
from mapped registers. Clock power is a subset of dynamic power; do not add it
twice.
