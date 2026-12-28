package CoreMonitor;

import RV32I_Types::*;
import PerformanceCounters::*;

// Sticky trap recorder, drained-halt detector, WB retirement observation,
// and performance counter wrapper.

interface CoreMonitor_Ifc;
    method Action update(
        ExceptionInfo exc,
        Bit#(32)      faultPc,
        Bool          backendEmpty,
        MemWbPacket   writeback,
        Bool          stall,
        Bool          redirect,
        UInt#(3)      killedSlots
    );
    method Bool       stopped();
    method CoreStatus status(MemWbPacket writeback, Bool backendEmpty);
endinterface

module mkCoreMonitor #(Integer redirectPenalty) (CoreMonitor_Ifc);
    Reg#(Bool)     trapValid <- mkReg(False);
    Reg#(Bit#(32)) trapPc    <- mkReg(32'd0);
    Reg#(Bit#(32)) trapCause <- mkReg(32'd0);
    Reg#(Bit#(32)) trapValue <- mkReg(32'd0);

    PerformanceCounters_Ifc counters <- mkPerformanceCounters(redirectPenalty);

    method Action update(
        ExceptionInfo exc,
        Bit#(32)      faultPc,
        Bool          backendEmpty,
        MemWbPacket   writeback,
        Bool          stall,
        Bool          redirect,
        UInt#(3)      killedSlots
    );
        Bool halted = trapValid && backendEmpty;
        Bool retire = writeback.valid;

        if (exc.fault && !trapValid) begin
            trapValid <= True;
            trapPc    <= faultPc;
            trapCause <= exc.cause;
            trapValue <= exc.value;
        end

        counters.update(!halted, retire, writeback.control, stall, redirect, killedSlots);
    endmethod

    method Bool stopped();
        return trapValid;
    endmethod

    method CoreStatus status(MemWbPacket writeback, Bool backendEmpty);
        Bool halted   = trapValid && backendEmpty;
        Bool retire   = writeback.valid;
        Bool rdWrite  = retire && writeback.control.regWrite && (writeback.rd != 5'd0);
        return CoreStatus {
            trapValid:         trapValid,
            halted:            halted,
            trapPc:            trapPc,
            trapCause:         trapCause,
            trapValue:         trapValue,
            retireValid:       retire,
            retirePc:          writeback.pc,
            retireInstruction: writeback.instruction,
            retireRdWrite:     rdWrite,
            retireRd:          writeback.rd,
            retireValue:       rdWrite ? writeback.value : 32'd0,
            performance:       counters.stats()
        };
    endmethod
endmodule

endpackage
