# Forwarding and Hazards (BSV)

## Shared Dependency Rule

A producer matches consumer source `rsN` only when:
- the consumer actually uses `rsN` (`usesRs1` / `usesRs2`),
- `rsN != 5'd0`,
- the producer packet is `valid`,
- `regWrite` is `True`, and
- the producer's `rd == rsN`.

This excludes `x0`, bubbles, stores (for `rd`), conditional branches (for `rd`),
`FENCE`, and unused register bit-fields inside immediates. Source 1 and source 2
bypass decisions are independent. Branch comparisons and store data share the
forwarded `rs2` value; `JALR` and address generation share the forwarded `rs1`
value.

`RegisterFile` additionally performs explicit combinational `WB -> ID`
write-through via `readRs1Bypass` / `readRs2Bypass`, covering writers leaving
`WB` in the same cycle a consumer reads in `ID`.

## Forwarding Priority (`ForwardingUnit.bsv`)

| Priority | Condition | Selection / Value |
| --- | --- | --- |
| 1 | `EX/MEM` valid, writing, nonzero `rd` matches used `rsN`, and `!memRead` | `FWD_MEM` (`2'b10`): forward `exMemQ.result` (ALU result or `pc + 4`) |
| 1 (block) | Same nearest producer is a load (`memRead == True`) | `FWD_REG` (`2'b00`): never forward load address and **block older `MEM/WB` match** |
| 2 | No `EX/MEM` match; `MEM/WB` valid, writing, matching `rd` | `FWD_WB` (`2'b01`): forward `memWbQ.value` (includes extended loads) |
| 3 | No match, unused source, or `x0` | `FWD_REG` (`2'b00`): captured register value from `ID/EX` |

Blocking older `MEM/WB` matches behind a matching `EX/MEM` load preserves
newest-writer priority at the selector boundary. No combinational
data-memory-to-`EX` bypass exists.

## Load-Use Hazard Detection (`HazardDetectionUnit.bsv`)

```bsv
Bool stall = decodeValid && executeValid && executeLoad && (executeRd != 5'd0) &&
             ((usesRs1 && (rs1 == executeRd)) ||
              (usesRs2 && (rs2 == executeRd)));
```

When `stall` is `True` (and no higher-priority fault/redirect/stop is active):
- `pcWrite = False` (holds `pcQ`),
- `ifIdWrite = False` (holds `IF/ID`),
- `idExFlush = True` (inserts bubble into `ID/EX`), and
- `EX/MEM` and `MEM/WB` advance normally so the load reaches `WB`.

This covers load-to-ALU, load-to-branch, load-to-`JALR`, load-to-store-address,
and load-to-store-data dependencies with a single bubble. Back-to-back ALU
dependencies never stall.

## Control Arbitration Priority

Inside `RV32I_5StageCore.step`:

1. **Reset (`RST_N == 0`):** clears `pcQ`, pipeline regs, `x1..x31`, trap state, and counters.
2. **Fault or sticky stop (`exc.fault || stopped`):** holds `pcQ`, suppresses `EX/MEM`, flushes `IF/ID` and `ID/EX`, lets older `MEM`/`WB` drain.
3. **Taken redirect (`br.taken && !exc.fault`):** loads `pcQ <= br.target`, flushes `IF/ID` and `ID/EX`, overrides any younger load-use stall.
4. **Load-use stall (`haz.stall`):** holds `pcQ` and `IF/ID`, inserts bubble into `ID/EX`.
5. **Normal advance:** increments `pcQ` by 4 and advances all stages.

Because everything executes inside one `Action` method (`step`) driven by one
rule (`rl_step`), BSC enforces atomic updates per clock edge with no partial
inter-rule hazard races.
