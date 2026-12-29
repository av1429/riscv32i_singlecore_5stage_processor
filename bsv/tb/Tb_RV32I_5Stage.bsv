package Tb_RV32I_5Stage;

import DesignParameters::*;
import RV32I_Types::*;
import RV32I_5StageTop::*;

// Bluesim testbench for mkRV32I_5StageTopParam.
//
// Loads word-indexed hex images from:
//   build/sim/imem.hex
//   build/sim/dmem.hex
//
// Runs until status.halted == True (or cycleTimeout), prints retired instructions
// (full trace when run with +trace), reports final trap metadata, dumps the first
// 20 DMEM words for signature checking, and emits a CSV row matching
// reports/measurements_template.csv.

typedef enum {
    TB_RUN,
    TB_DUMP_DMEM,
    TB_REPORT,
    TB_DONE
} TbState deriving (Bits, Eq, FShow);

(* synthesize *)
module mkTb_RV32I_5Stage (Empty);
    String imemHex = "build/sim/imem.hex";
    String dmemHex = "build/sim/dmem.hex";

    RV32I_5StageTopDebug_Ifc dut <- mkRV32I_5StageTopParam(
        defaultResetPC,
        defaultIMemBase,
        defaultDMemBase,
        defaultIMemWords,
        defaultDMemWords,
        imemHex,
        dmemHex
    );

    UInt#(32) cycleTimeout = 200000;
    UInt#(5)  dumpWords    = 20;

    Reg#(TbState)   state       <- mkReg(TB_RUN);
    Reg#(UInt#(32)) tbCycles    <- mkReg(0);
    Reg#(UInt#(5))  dumpIdx     <- mkReg(0);
    Reg#(Bool)      traceEnable <- mkReg(False);
    Reg#(Bool)      initDone    <- mkReg(False);
    Reg#(Bool)      timedOut    <- mkReg(False);

    rule rl_init (!initDone);
        Bool tr <- $test$plusargs("trace");
        traceEnable <= tr;
        initDone    <= True;
    endrule

    rule rl_run (initDone && state == TB_RUN);
        CoreStatus st = dut.status();

        if (st.retireValid && traceEnable) begin
            $display("RETIRE cyc=%0d pc=0x%08x instr=0x%08x rd_wr=%0d rd=x%0d val=0x%08x",
                     tbCycles, st.retirePc, st.retireInstruction,
                     pack(st.retireRdWrite), st.retireRd, st.retireValue);
        end

        if (st.halted) begin
            state <= TB_DUMP_DMEM;
            dumpIdx <= 0;
        end
        else if (tbCycles >= cycleTimeout) begin
            timedOut <= True;
            state    <= TB_REPORT;
        end
        else begin
            tbCycles <= tbCycles + 1;
        end
    endrule

    rule rl_dump_dmem (initDone && state == TB_DUMP_DMEM);
        Bit#(32) addr = defaultDMemBase + (zeroExtend(pack(dumpIdx)) << 2);
        Bit#(32) word = dut.readDmemWord(addr);
        $display("DMEM[0x%08x]=0x%08x", addr, word);

        if (dumpIdx == (dumpWords - 1))
            state <= TB_REPORT;
        else
            dumpIdx <= dumpIdx + 1;
    endrule

    rule rl_report (initDone && state == TB_REPORT);
        CoreStatus       st = dut.status();
        PerformanceStats p  = st.performance;

        $display("RESULT halted=%0d timeout=%0d trap_valid=%0d trap_cause=%0d trap_pc=0x%08x trap_value=0x%08x",
                 pack(st.halted), pack(timedOut), pack(st.trapValid),
                 st.trapCause, st.trapPc, st.trapValue);
        $display("TRAP_ECALL_OK=%0d", pack(st.halted && !timedOut && st.trapValid && (st.trapCause == 32'd11)));
        $display("CSV:five_stage,workload,run1,bluesim,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,",
                 p.cycles, p.instructions, p.branches, p.loads, p.stores,
                 p.stalls, p.flushCycles, p.redirects, p.flushedSlots);
        state <= TB_DONE;
    endrule

    rule rl_finish (initDone && state == TB_DONE);
        $finish(0);
    endrule
endmodule

endpackage
