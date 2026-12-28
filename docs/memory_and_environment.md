# Memory and Execution-Environment Contract (BSV)

## Core Interface (`RV32I_5StageCore_Ifc`)

`mkRV32I_5StageCore` exposes a synchronous-clock, fixed zero-wait Harvard
interface and a packed `CoreStatus` observation method. Addresses are **byte**
addresses. There is no ready/valid handshake, request queue, bus-error input,
interrupt input, or debug resume mechanism.

| Method / Port | Direction | Contract |
| --- | --- | --- |
| `CLK` / `RST_N` | input | Rising clock edge / synchronous active-low reset (BSC default) |
| `imemRequest()` | output | Active instruction read; `True` whenever `!monitor.stopped()` |
| `imemAddress()` | output | Current byte PC (`pcQ`), registered state only |
| `dmemRequest()` | output | Packed `MemRequest` from registered `exMemQ`: `request`, `write`, word-aligned `address`, `writeWord`, `byteEnable` |
| `step(imemInstruction, dmemReadWord)` | action input | Single-cycle pipeline advance consuming combinational IMEM/DMEM read responses |
| `status()` | output (`always_ready`) | Sticky trap record, `halted`, WB retirement stream, and `PerformanceStats` |

In [RV32I_5StageTop.bsv](../bsv/top/RV32I_5StageTop.bsv), rule `rl_step` reads
`imem` and `dmem` combinationally from the registered request outputs, issues
synchronous byte-enabled writes via `dmem.write`, and calls `core.step`.

Instruction reads must be side-effect-free because wrong-path fetches occur.
Data accesses are in-order, non-speculative, and at most one per cycle. Reads
complete combinationally within `MEM`; writes commit on the rising edge ending
`MEM`.

## Little-Endian Lane Semantics

For aligned read word `0x80FF7F01` at address `A`, bytes `A+0..A+3` are
`01, 7F, FF, 80`:
- `LBU` at `A+2` returns `0x000000FF`; `LB` returns `0xFFFFFFFF`.
- `LHU` at `A+2` returns `0x000080FF`; `LH` returns `0xFFFF80FF`.

| Access | Natural alignment | `byteEnable` mask |
| --- | --- | --- |
| Byte (`LB`/`LBU`/`SB`) | Any address | `4'b0001 << address[1:0]` |
| Halfword (`LH`/`LHU`/`SH`) | `address[0] == 0` | `4'b0011 << address[1:0]` |
| Word (`LW`/`SW`) | `address[1:0] == 00` | `4'b1111` |

Alignment is checked in `EX` before `MEM`; misaligned operations cannot assert
`dmemRequest.request`. Subword stores compute a masked word update inside
[DataMemory.bsv](../bsv/common/DataMemory.bsv) before calling `mem.upd`.

## Example `RegFile` Memories

Default parameters in [DesignParameters.bsv](../bsv/common/DesignParameters.bsv):
- `defaultResetPC   = 32'h0000_0000`
- `defaultIMemBase  = 32'h0000_0000`, `defaultIMemWords = 1024` (4 KiB)
- `defaultDMemBase  = 32'h0001_0000`, `defaultDMemWords = 1024` (4 KiB)
- `defaultIMemInitFile = ""`, `defaultDMemInitFile = ""`

Both memories use BSV `RegFile#(Bit#(32), Bit#(32))`:
- When `initFile == ""`, `mkRegFile(0, fromInteger(words - 1))` leaves contents
  unspecified. Reset does **not** clear memory arrays.
- When `initFile != ""`, `mkRegFileLoad(initFile, 0, fromInteger(words - 1))`
  loads one 32-bit hex word per line (zero-based relative to that memory's base),
  emitting `$readmemh` in generated Verilog and loading directly in Bluesim.
- Out-of-range reads return `32'd0` (which decodes as an illegal instruction in
  `IMEM`); out-of-range `DMEM` writes are ignored. No access faults exist.
- Synchronous-read FPGA BRAM / ASIC SRAM macros are not drop-in replacements
  without adding pipeline wait/latency logic.

## Stop-and-Report Exception Behavior

All implemented exceptions resolve in `EX` ([ExceptionUnit.bsv](../bsv/common/ExceptionUnit.bsv))
in priority order:

| Fault | `trapCause` | `trapPc` | `trapValue` |
| --- | --- | --- | --- |
| Current instruction PC misaligned | `0` | Faulting PC | Faulting PC |
| Illegal instruction encoding | `2` | Faulting PC | Instruction word |
| `ECALL` | `11` | `ECALL` PC | `0` |
| `EBREAK` | `3` | `EBREAK` PC | `EBREAK` PC |
| Taken branch/jump target misaligned | `0` | Control instruction PC | Target after `JALR` bit-0 clear |
| Load address misaligned | `4` | Load PC | Byte effective address |
| Store address misaligned | `6` | Store PC | Byte effective address |

Cause numbers are RISC-V-like external metadata; no CSRs (`mcause`, `mepc`,
`mtval`), trap vectors, privilege modes, or `MRET` exist. On the fault edge,
the sticky trap record latches, `pcQ` holds, the faulting `EX/MEM` packet is
suppressed, and younger slots flush. Older `MEM`/`WB` instructions finish and
retire; `status.halted` asserts once `EX/MEM` and `MEM/WB` are empty. Reset
(`RST_N == 0`) is the only resume mechanism.
