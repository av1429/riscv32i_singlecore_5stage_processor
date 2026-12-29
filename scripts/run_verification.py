#!/usr/bin/env python3
"""Run Bluesim verification across RV32I workloads and trap/edge-case tests.

For each program, computes an independent golden RV32I execution trace from
the assembled imem.hex/dmem.hex images, executes the compiled Bluesim testbench
binary, compares final trap metadata, retired instruction counts, and DMEM
signature words against the golden model, and writes a CSV of the 5 benchmark
workloads compatible with scripts/performance_analysis.py.
"""
import argparse
import csv
from pathlib import Path
import re
import shutil
import subprocess
import sys

CORE_WORKLOADS = ["arithmetic", "branch", "memory", "mixed", "dependency"]
EDGE_TESTS = [
    "edge_cases",
    "trap_misaligned_lh",
    "trap_misaligned_lw",
    "trap_misaligned_sh",
    "trap_misaligned_sw",
    "trap_misaligned_jalr",
    "trap_illegal",
    "trap_ebreak",
    "trap_ecall_drain",
]

IMEM_BASE = 0x0000_0000
DMEM_BASE = 0x0001_0000
MEM_WORDS = 1024
DUMP_WORDS = 20

CSV_HEADER = [
    "design", "workload", "run_id", "source", "cycles", "instructions_retired",
    "branch_instructions", "load_instructions", "store_instructions",
    "stall_cycles", "flush_cycles", "redirect_events", "flushed_slots",
    "clock_period_ns",
]


def s32(val: int) -> int:
    val &= 0xFFFF_FFFF
    return val - 0x1_0000_0000 if val & 0x8000_0000 else val


def sext(val: int, bits: int) -> int:
    sign = 1 << (bits - 1)
    return (val & (sign - 1)) - (val & sign)


def load_hex(path: Path) -> list[int]:
    return [int(line.strip(), 16) for line in path.read_text(encoding="utf-8").splitlines() if line.strip()]


def golden_run(imem: list[int], dmem_init: list[int], max_steps: int = 200_000) -> dict:
    """Independent functional RV32I reference simulator matching the repo contract."""
    regs = [0] * 32
    dmem = list(dmem_init)
    pc = IMEM_BASE
    retired = 0
    branches = 0
    loads = 0
    stores = 0
    redirects = 0
    trap_cause = None
    trap_pc = None
    trap_value = None

    def read_imem(addr: int) -> int:
        idx = (addr - IMEM_BASE) >> 2
        if addr >= IMEM_BASE and 0 <= idx < len(imem):
            return imem[idx]
        return 0

    def read_dmem_word(addr: int) -> int:
        idx = (addr - DMEM_BASE) >> 2
        if addr >= DMEM_BASE and 0 <= idx < len(dmem):
            return dmem[idx]
        return 0

    def write_dmem_bytes(addr: int, val: int, mask: int) -> None:
        idx = (addr - DMEM_BASE) >> 2
        if not (addr >= DMEM_BASE and 0 <= idx < len(dmem)):
            return
        old = dmem[idx]
        new_word = old
        for lane in range(4):
            if mask & (1 << lane):
                byte_mask = 0xFF << (lane * 8)
                new_word = (new_word & ~byte_mask) | (val & byte_mask)
        dmem[idx] = new_word & 0xFFFF_FFFF

    for _ in range(max_steps):
        if pc & 3:
            trap_cause, trap_pc, trap_value = 0, pc, pc
            break

        instr = read_imem(pc)
        op = instr & 0x7F
        rd = (instr >> 7) & 0x1F
        f3 = (instr >> 12) & 0x7
        rs1 = (instr >> 15) & 0x1F
        rs2 = (instr >> 20) & 0x1F
        f7 = (instr >> 25) & 0x7F
        f12 = (instr >> 20) & 0xFFF

        imm_i = sext(instr >> 20, 12)
        imm_s = sext((f7 << 5) | rd, 12)
        imm_b = sext(
            (((instr >> 31) & 1) << 12)
            | (((instr >> 7) & 1) << 11)
            | (((instr >> 25) & 0x3F) << 5)
            | (((instr >> 8) & 0xF) << 1),
            13,
        )
        imm_u = instr & 0xFFFF_F000
        imm_j = sext(
            (((instr >> 31) & 1) << 20)
            | (((instr >> 12) & 0xFF) << 12)
            | (((instr >> 20) & 1) << 11)
            | (((instr >> 21) & 0x3FF) << 1),
            21,
        )

        next_pc = (pc + 4) & 0xFFFF_FFFF
        v1 = regs[rs1]
        v2 = regs[rs2]

        if op == 0b0110011:  # OP
            key = (f7 << 3) | f3
            if key == 0b0000000_000:
                res = (v1 + v2) & 0xFFFF_FFFF
            elif key == 0b0100000_000:
                res = (v1 - v2) & 0xFFFF_FFFF
            elif key == 0b0000000_001:
                res = (v1 << (v2 & 31)) & 0xFFFF_FFFF
            elif key == 0b0000000_010:
                res = 1 if s32(v1) < s32(v2) else 0
            elif key == 0b0000000_011:
                res = 1 if v1 < v2 else 0
            elif key == 0b0000000_100:
                res = v1 ^ v2
            elif key == 0b0000000_101:
                res = v1 >> (v2 & 31)
            elif key == 0b0100000_101:
                res = (s32(v1) >> (v2 & 31)) & 0xFFFF_FFFF
            elif key == 0b0000000_110:
                res = v1 | v2
            elif key == 0b0000000_111:
                res = v1 & v2
            else:
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
            if rd:
                regs[rd] = res
        elif op == 0b0010011:  # OP-IMM
            sh = rs2
            if f3 == 0:
                res = (v1 + imm_i) & 0xFFFF_FFFF
            elif f3 == 2:
                res = 1 if s32(v1) < imm_i else 0
            elif f3 == 3:
                res = 1 if v1 < (imm_i & 0xFFFF_FFFF) else 0
            elif f3 == 4:
                res = v1 ^ (imm_i & 0xFFFF_FFFF)
            elif f3 == 6:
                res = v1 | (imm_i & 0xFFFF_FFFF)
            elif f3 == 7:
                res = v1 & (imm_i & 0xFFFF_FFFF)
            elif f3 == 1 and f7 == 0:
                res = (v1 << sh) & 0xFFFF_FFFF
            elif f3 == 5 and f7 == 0:
                res = v1 >> sh
            elif f3 == 5 and f7 == 0b0100000:
                res = (s32(v1) >> sh) & 0xFFFF_FFFF
            else:
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
            if rd:
                regs[rd] = res
        elif op == 0b0000011:  # LOAD
            addr = (v1 + imm_i) & 0xFFFF_FFFF
            if f3 not in (0, 1, 2, 4, 5):
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
            if (f3 in (1, 5) and (addr & 1)) or (f3 == 2 and (addr & 3)):
                trap_cause, trap_pc, trap_value = 4, pc, addr
                break
            word = read_dmem_word(addr & ~3)
            shifted = word >> ((addr & 3) * 8)
            if f3 == 0:
                res = sext(shifted & 0xFF, 8) & 0xFFFF_FFFF
            elif f3 == 1:
                res = sext(shifted & 0xFFFF, 16) & 0xFFFF_FFFF
            elif f3 == 2:
                res = shifted & 0xFFFF_FFFF
            elif f3 == 4:
                res = shifted & 0xFF
            else:
                res = shifted & 0xFFFF
            if rd:
                regs[rd] = res
            loads += 1
        elif op == 0b0100011:  # STORE
            addr = (v1 + imm_s) & 0xFFFF_FFFF
            if f3 not in (0, 1, 2):
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
            if (f3 == 1 and (addr & 1)) or (f3 == 2 and (addr & 3)):
                trap_cause, trap_pc, trap_value = 6, pc, addr
                break
            off = addr & 3
            mask = (1 << off) if f3 == 0 else ((3 << off) if f3 == 1 else 0xF)
            write_dmem_bytes(addr & ~3, (v2 << (off * 8)) & 0xFFFF_FFFF, mask)
            stores += 1
        elif op == 0b1100011:  # BRANCH
            if f3 == 0:
                taken = v1 == v2
            elif f3 == 1:
                taken = v1 != v2
            elif f3 == 4:
                taken = s32(v1) < s32(v2)
            elif f3 == 5:
                taken = s32(v1) >= s32(v2)
            elif f3 == 6:
                taken = v1 < v2
            elif f3 == 7:
                taken = v1 >= v2
            else:
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
            branches += 1
            if taken:
                tgt = (pc + imm_b) & 0xFFFF_FFFF
                if tgt & 3:
                    trap_cause, trap_pc, trap_value = 0, pc, tgt
                    break
                next_pc = tgt
                redirects += 1
        elif op == 0b1101111:  # JAL
            tgt = (pc + imm_j) & 0xFFFF_FFFF
            if tgt & 3:
                trap_cause, trap_pc, trap_value = 0, pc, tgt
                break
            if rd:
                regs[rd] = (pc + 4) & 0xFFFF_FFFF
            next_pc = tgt
            redirects += 1
        elif op == 0b1100111:  # JALR
            if f3 != 0:
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
            tgt = (v1 + imm_i) & 0xFFFF_FFFE
            if tgt & 3:
                trap_cause, trap_pc, trap_value = 0, pc, tgt
                break
            if rd:
                regs[rd] = (pc + 4) & 0xFFFF_FFFF
            next_pc = tgt
            redirects += 1
        elif op == 0b0110111:  # LUI
            if rd:
                regs[rd] = imm_u
        elif op == 0b0010111:  # AUIPC
            if rd:
                regs[rd] = (pc + imm_u) & 0xFFFF_FFFF
        elif op == 0b0001111:  # FENCE
            if f3 != 0:
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
        elif op == 0b1110011:  # SYSTEM
            if f3 == 0 and rs1 == 0 and rd == 0 and f12 == 0:
                trap_cause, trap_pc, trap_value = 11, pc, 0
                break
            elif f3 == 0 and rs1 == 0 and rd == 0 and f12 == 1:
                trap_cause, trap_pc, trap_value = 3, pc, pc
                break
            else:
                trap_cause, trap_pc, trap_value = 2, pc, instr
                break
        else:
            trap_cause, trap_pc, trap_value = 2, pc, instr
            break

        retired += 1
        regs[0] = 0
        pc = next_pc
    else:
        raise RuntimeError("Golden simulator timed out")

    return {
        "trap_cause": trap_cause,
        "trap_pc": trap_pc,
        "trap_value": trap_value,
        "instructions": retired,
        "branches": branches,
        "loads": loads,
        "stores": stores,
        "redirects": redirects,
        "dmem": dmem,
    }


def parse_bluesim_output(output: str) -> dict:
    dmem = {}
    for m in re.finditer(r"DMEM\[0x([0-9a-fA-F]+)\]=0x([0-9a-fA-F]+)", output):
        dmem[int(m.group(1), 16)] = int(m.group(2), 16)

    res_match = re.search(
        r"RESULT halted=(\d+) timeout=(\d+) trap_valid=(\d+) trap_cause=(\d+) "
        r"trap_pc=0x([0-9a-fA-F]+) trap_value=0x([0-9a-fA-F]+)",
        output,
    )
    if not res_match:
        raise RuntimeError(f"Missing RESULT line in Bluesim output:\n{output}")

    csv_match = re.search(r"^CSV:(.+)$", output, re.MULTILINE)
    if not csv_match:
        raise RuntimeError(f"Missing CSV line in Bluesim output:\n{output}")

    csv_fields = csv_match.group(1).strip().split(",")
    return {
        "halted": int(res_match.group(1)) == 1,
        "timeout": int(res_match.group(2)) == 1,
        "trap_valid": int(res_match.group(3)) == 1,
        "trap_cause": int(res_match.group(4)),
        "trap_pc": int(res_match.group(5), 16),
        "trap_value": int(res_match.group(6), 16),
        "dmem": dmem,
        "csv_fields": csv_fields,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--sim-bin", required=True, type=Path)
    parser.add_argument("--workloads-dir", required=True, type=Path)
    parser.add_argument("--csv-out", required=True, type=Path)
    args = parser.parse_args()

    sim_dir = args.sim_bin.parent
    programs = CORE_WORKLOADS + EDGE_TESTS
    all_ok = True
    csv_rows = []

    print(
        f"{'Program':<22} {'Status':<6} {'Cause':>5} {'Cycles':>7} {'Instr':>6} "
        f"{'CPI':>6} {'Stalls':>6} {'Redir':>5} {'Notes'}"
    )
    print("-" * 100)

    for name in programs:
        imem_src = args.workloads_dir / name / "imem.hex"
        dmem_src = args.workloads_dir / name / "dmem.hex"
        shutil.copyfile(imem_src, sim_dir / "imem.hex")
        shutil.copyfile(dmem_src, sim_dir / "dmem.hex")

        golden = golden_run(load_hex(imem_src), load_hex(dmem_src))
        proc = subprocess.run([str(args.sim_bin)], capture_output=True, text=True, check=True)
        dut = parse_bluesim_output(proc.stdout)

        notes = []
        ok = True
        if not dut["halted"] or dut["timeout"] or not dut["trap_valid"]:
            ok = False
            notes.append(f"halted={dut['halted']},timeout={dut['timeout']}")
        if dut["trap_cause"] != golden["trap_cause"]:
            ok = False
            notes.append(f"cause dut={dut['trap_cause']} exp={golden['trap_cause']}")
        if dut["trap_pc"] != golden["trap_pc"]:
            ok = False
            notes.append(f"trap_pc dut=0x{dut['trap_pc']:x} exp=0x{golden['trap_pc']:x}")
        if dut["trap_value"] != golden["trap_value"]:
            ok = False
            notes.append(f"trap_val dut=0x{dut['trap_value']:x} exp=0x{golden['trap_value']:x}")

        fields = dut["csv_fields"]
        cycles = int(fields[4])
        instr = int(fields[5])
        branches = int(fields[6])
        loads = int(fields[7])
        stores = int(fields[8])
        stalls = int(fields[9])
        redirects = int(fields[11])

        if (instr, branches, loads, stores, redirects) != (
            golden["instructions"], golden["branches"], golden["loads"],
            golden["stores"], golden["redirects"],
        ):
            ok = False
            notes.append(
                f"cnt dut=({instr},{branches},{loads},{stores},{redirects}) "
                f"exp=({golden['instructions']},{golden['branches']},{golden['loads']},"
                f"{golden['stores']},{golden['redirects']})"
            )

        for i in range(DUMP_WORDS):
            addr = DMEM_BASE + i * 4
            got = dut["dmem"].get(addr, None)
            exp = golden["dmem"][i]
            if got != exp:
                ok = False
                notes.append(f"DMEM[0x{addr:08x}] dut=0x{got:08x} exp=0x{exp:08x}")
                break

        # Extra explicit checks for edge_cases and trap_ecall_drain
        if name == "edge_cases":
            sig_fail = dut["dmem"].get(DMEM_BASE + 28, 0xFFFFFFFF)
            sig_load = dut["dmem"].get(DMEM_BASE + 32, 0)
            if sig_fail != 0 or sig_load != 0xCAFEBABE:
                ok = False
                notes.append(f"edge sig=({sig_fail:#x},{sig_load:#x})")
        elif name == "trap_ecall_drain":
            drained = dut["dmem"].get(DMEM_BASE, 0)
            if drained != 0x12345678:
                ok = False
                notes.append(f"drain DMEM[0]=0x{drained:08x}")

        cpi = (cycles / instr) if instr else float("nan")
        status_str = "PASS" if ok else "FAIL"
        if not ok:
            all_ok = False
        print(
            f"{name:<22} {status_str:<6} {dut['trap_cause']:>5} {cycles:>7} {instr:>6} "
            f"{cpi:>6.3f} {stalls:>6} {redirects:>5} {'; '.join(notes) or 'exact golden match'}"
        )

        if name in CORE_WORKLOADS:
            fields[1] = name
            csv_rows.append(fields)

    args.csv_out.parent.mkdir(parents=True, exist_ok=True)
    with args.csv_out.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(CSV_HEADER)
        writer.writerows(csv_rows)

    print("-" * 100)
    print(f"Wrote {len(csv_rows)} workload rows to {args.csv_out}.")
    return 0 if all_ok else 1


if __name__ == "__main__":
    sys.exit(main())
