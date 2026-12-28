package RV32I_5StageCore;

import DesignParameters::*;
import RV32I_Types::*;
import ALU::*;
import RegisterFile::*;
import DecodeStage::*;
import ForwardingMux::*;
import MemoryStage::*;
import ExceptionUnit::*;
import CoreMonitor::*;
import PipelineRegisters::*;
import ForwardingUnit::*;
import HazardDetectionUnit::*;
import BranchControl::*;

// Modular in-order single-issue 5-stage RV32I core (IF / ID / EX / MEM / WB).
//
// Interface split prevents combinational loops through external zero-wait memories:
//   - imemRequest(), imemAddress(), dmemRequest() depend purely on registered state.
//   - step(imemInstruction, dmemReadWord) executes one pipeline advance per cycle.
//
// Priority order:
//   reset > fault / sticky stop > redirect > load-use stall > normal advance.

interface RV32I_5StageCore_Ifc;
    method Bool       imemRequest();
    method Bit#(32)   imemAddress();
    method MemRequest dmemRequest();
    method Action     step(Bit#(32) imemInstruction, Bit#(32) dmemReadWord);
    method CoreStatus status();
endinterface

module mkRV32I_5StageCoreParam #(Bit#(32) resetPC) (RV32I_5StageCore_Ifc);
    Reg#(Bit#(32)) pcQ <- mkReg(resetPC);

    PipelineRegisters_Ifc   pipe     <- mkPipelineRegisters;
    RegisterFile_Ifc        rf       <- mkRegisterFile;
    DecodeStage_Ifc         decStage <- mkDecodeStage;
    ForwardingUnit_Ifc      fwdUnit  <- mkForwardingUnit;
    ForwardingMux_Ifc       rs1Mux   <- mkForwardingMux;
    ForwardingMux_Ifc       rs2Mux   <- mkForwardingMux;
    HazardDetectionUnit_Ifc hazUnit  <- mkHazardDetectionUnit;
    ALU_Ifc                 alu      <- mkALU;
    BranchControl_Ifc       brCtrl   <- mkBranchControl;
    ExceptionUnit_Ifc       excUnit  <- mkExceptionUnit;
    MemoryStage_Ifc         memStage <- mkMemoryStage;
    CoreMonitor_Ifc         monitor  <- mkCoreMonitor(defaultRedirectPenalty5Stage);

    function Bool isBackendEmpty();
        return !pipe.exMem().valid && !pipe.memWb().valid;
    endfunction

    // Output-side request helpers depend only on registered pipeline state.
    method Bool imemRequest();
        return !monitor.stopped();
    endmethod

    method Bit#(32) imemAddress();
        return pcQ;
    endmethod

    method MemRequest dmemRequest();
        return memoryStageEvaluate(pipe.exMem(), 32'd0).memReq;
    endmethod

    method Action step(Bit#(32) imemInstruction, Bit#(32) dmemReadWord);
        IfIdPacket  ifIdQ  = pipe.ifId();
        IdExPacket  idExQ  = pipe.idEx();
        ExMemPacket exMemQ = pipe.exMem();
        MemWbPacket memWbQ = pipe.memWb();
        Bool        stopped = monitor.stopped();

        // WB stage: register writeback (with explicit WB->ID bypass into decode).
        Bool wbWriteEn = memWbQ.valid && memWbQ.control.regWrite;
        if (wbWriteEn)
            rf.write(memWbQ.rd, memWbQ.value);

        // ID stage: decode and register read with WB->ID write-through.
        Bit#(5)    decodeRs1 = decStage.rs1Index(ifIdQ);
        Bit#(5)    decodeRs2 = decStage.rs2Index(ifIdQ);
        Bit#(32)   rfRs1     = rf.readRs1Bypass(decodeRs1, wbWriteEn, memWbQ.rd, memWbQ.value);
        Bit#(32)   rfRs2     = rf.readRs2Bypass(decodeRs2, wbWriteEn, memWbQ.rd, memWbQ.value);
        IdExPacket idExD     = decStage.decode(ifIdQ, rfRs1, rfRs2);

        // EX stage: forwarding priority (EX/MEM nonload > MEM/WB > captured reg;
        // matching MEM load blocks older WB definition).
        ForwardSelects fwdSel = fwdUnit.select(
            idExQ.rs1, idExQ.rs2,
            idExQ.control.usesRs1, idExQ.control.usesRs2,
            exMemQ.valid, exMemQ.control.regWrite, exMemQ.control.memRead, exMemQ.rd,
            memWbQ.valid, memWbQ.control.regWrite, memWbQ.rd
        );
        Bit#(32) rs1Val = rs1Mux.select(fwdSel.rs1Select, idExQ.rs1Value, exMemQ.result, memWbQ.value);
        Bit#(32) rs2Val = rs2Mux.select(fwdSel.rs2Select, idExQ.rs2Value, exMemQ.result, memWbQ.value);

        // Load-use hazard detection between ID and EX.
        HazardDecision haz = hazUnit.detect(
            ifIdQ.valid, idExD.control.usesRs1, idExD.control.usesRs2,
            decodeRs1, decodeRs2,
            idExQ.valid, idExQ.control.memRead, idExQ.rd
        );

        // ALU operand selection and computation.
        Bit#(32) operandA;
        case (idExQ.control.aSelect)
            A_PC:    operandA = idExQ.pc;
            A_ZERO:  operandA = 32'd0;
            default: operandA = rs1Val;
        endcase
        Bit#(32) operandB  = idExQ.control.bImmediate ? idExQ.immediate : rs2Val;
        Bit#(32) aluResult = alu.compute(operandA, operandB, idExQ.control.aluOp);

        // Branch/jump resolution and exception detection (EX stage, before MEM).
        Bool exActive = idExQ.valid && !stopped;
        BranchResult  br  = brCtrl.evaluate(exActive, idExQ.control, idExQ.pc, idExQ.immediate,
                                            rs1Val, rs2Val, aluResult);
        ExceptionInfo exc = excUnit.check(exActive, idExQ.pc, idExQ.instruction, idExQ.control,
                                          br.taken, br.target, aluResult);

        Bool redirect = br.taken && !exc.fault;
        Bool imemReq  = !stopped;

        // Next IF/ID packet.
        IfIdPacket ifIdD = IfIdPacket {
            valid:       imemReq,
            pc:          pcQ,
            instruction: imemInstruction
        };

        // Next EX/MEM packet (suppressed on fault or sticky stop).
        ExMemPacket exMemD = ExMemPacket {
            valid:       idExQ.valid && !exc.fault && !stopped,
            pc:          idExQ.pc,
            instruction: idExQ.instruction,
            rd:          idExQ.rd,
            result:      (idExQ.control.wbSelect == WB_PC4) ? (idExQ.pc + 32'd4) : aluResult,
            storeValue:  rs2Val,
            control:     idExQ.control
        };

        // MEM stage: evaluate load/store formatting and build next MEM/WB packet.
        MemWbPacket memWbD = memStage.evaluate(exMemQ, dmemReadWord).writeback;

        // Flushed slot count for redirect telemetry (ID slot + active IF slot).
        UInt#(3) killedSlots = (ifIdQ.valid ? 3'd1 : 3'd0) + (imemReq ? 3'd1 : 3'd0);

        // PC update: fault/stop > redirect > stall > PC+4.
        if (!stopped && !exc.fault) begin
            if (redirect)         pcQ <= br.target;
            else if (haz.pcWrite) pcQ <= pcQ + 32'd4;
        end

        // Advance pipeline registers with flush priority over stall.
        pipe.update(
            haz.ifIdWrite,
            redirect || exc.fault || stopped,
            haz.idExFlush || redirect || exc.fault || stopped,
            exc.fault || stopped,
            ifIdD, idExD, exMemD, memWbD
        );

        // Update sticky trap record and performance counters.
        monitor.update(
            exc,
            idExQ.pc,
            isBackendEmpty(),
            memWbQ,
            haz.stall && !redirect && !exc.fault && !stopped,
            redirect,
            killedSlots
        );
    endmethod

    method CoreStatus status();
        return monitor.status(pipe.memWb(), isBackendEmpty());
    endmethod
endmodule

(* synthesize *)
module mkRV32I_5StageCore (RV32I_5StageCore_Ifc);
    RV32I_5StageCore_Ifc core <- mkRV32I_5StageCoreParam(defaultResetPC);
    return core;
endmodule

endpackage
