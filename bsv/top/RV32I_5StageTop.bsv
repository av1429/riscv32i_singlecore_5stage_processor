package RV32I_5StageTop;

import DesignParameters::*;
import RV32I_Types::*;
import RV32I_5StageCore::*;
import InstructionMemory::*;
import DataMemory::*;

// Memory-backed integration top for the RV32I 5-stage core.
// Wires zero-wait Harvard IMEM (4 KiB @ 0x0000_0000) and DMEM (4 KiB @ 0x0001_0000)
// and exposes the stop-and-report CoreStatus observation interface.
//
// RV32I_5StageTopDebug_Ifc adds a read-only DMEM inspection method used by the
// Bluesim testbench; the synthesized mkRV32I_5StageTop wrapper exposes only status().

interface RV32I_5StageTop_Ifc;
    (* always_ready *)
    method CoreStatus status();
endinterface

interface RV32I_5StageTopDebug_Ifc;
    (* always_ready *)
    method CoreStatus status();
    method Bit#(32)   readDmemWord(Bit#(32) byteAddress);
endinterface

module mkRV32I_5StageTopParam #(
    Bit#(32) resetPC,
    Bit#(32) imemBase,
    Bit#(32) dmemBase,
    Integer  imemWords,
    Integer  dmemWords,
    String   imemInitFile,
    String   dmemInitFile
) (RV32I_5StageTopDebug_Ifc);

    RV32I_5StageCore_Ifc  core <- mkRV32I_5StageCoreParam(resetPC);
    InstructionMemory_Ifc imem <- mkInstructionMemory(imemWords, imemBase, imemInitFile);
    DataMemory_Ifc        dmem <- mkDataMemory(dmemWords, dmemBase, dmemInitFile);

    // Single-cycle pipeline step. Memory read requests come purely from registered state.
    rule rl_step;
        Bool       imemReq  = core.imemRequest();
        Bit#(32)   imemAddr = core.imemAddress();
        Bit#(32)   instr    = imem.read(imemReq, imemAddr);

        MemRequest dReq     = core.dmemRequest();
        Bit#(32)   dRead    = dmem.read(dReq.request, dReq.write, dReq.address);
        dmem.write(dReq.request, dReq.write, dReq.address, dReq.writeWord, dReq.byteEnable);

        core.step(instr, dRead);
    endrule

    method CoreStatus status();
        return core.status();
    endmethod

    method Bit#(32) readDmemWord(Bit#(32) byteAddress);
        return dmem.readWordDebug(byteAddress);
    endmethod
endmodule

(* synthesize *)
module mkRV32I_5StageTop (RV32I_5StageTop_Ifc);
    RV32I_5StageTopDebug_Ifc top <- mkRV32I_5StageTopParam(
        defaultResetPC,
        defaultIMemBase,
        defaultDMemBase,
        defaultIMemWords,
        defaultDMemWords,
        defaultIMemInitFile,
        defaultDMemInitFile
    );

    method CoreStatus status();
        return top.status();
    endmethod
endmodule

endpackage
