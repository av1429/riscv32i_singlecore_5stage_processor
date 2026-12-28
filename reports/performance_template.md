# Workload Performance (BSV 5-Stage) — NOT MEASURED

| Provenance | Value |
| --- | --- |
| Architecture / BSV revision | TBD |
| BSC version | TBD |
| Workload / binary hash / run ID | TBD |
| Image generation and memory configuration | TBD |
| Simulation tool and version / evidence path | TBD |
| Measurement start/end boundary | TBD |
| Reset, fill, drain, terminal `ECALL` policy | TBD |
| Actual clock period / timing closure evidence | TBD |

| Metric | Result | Unit / definition |
| --- | --- | --- |
| Instructions retired | NOT MEASURED | Includes non-writing valid instructions; excludes trapping instruction |
| Total cycles | NOT MEASURED | Matched observation window |
| CPI | NOT MEASURED | `cycles / instructions` |
| IPC | NOT MEASURED | `instructions / cycles` |
| Conditional branches | NOT MEASURED | Retired conditional branches (`branch != BR_NONE`) |
| Branch frequency | NOT MEASURED | `conditional branches / retired instructions` |
| Loads / stores | NOT MEASURED | Retired instruction counts |
| Load/store frequency | NOT MEASURED | `(loads + stores) / instructions` |
| Stall cycles | NOT MEASURED | Effective front-end load-use stall cycles |
| Flush cycles | NOT MEASURED | Cycles inside 2-cycle post-redirect refill window |
| Redirect events | NOT MEASURED | Taken branches plus `JAL`/`JALR`, excluding traps |
| Flushed slots | NOT MEASURED | Canceled valid `IF/ID` + active fetch slots on redirects |
| Elapsed workload time | NOT MEASURED | `cycles * actual clock period` |

Observations: TBD. Do not sum stall and flush counters as an exact CPI decomposition.
