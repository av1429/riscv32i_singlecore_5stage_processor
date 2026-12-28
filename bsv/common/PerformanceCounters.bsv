package PerformanceCounters;

import RV32I_Types::*;

// Nine 64-bit unsigned observation counters (not architectural CSRs).
// Uses a compact UInt#(2) register for the post-redirect refill window countdown
// (supports redirect penalties 0..3).

interface PerformanceCounters_Ifc;
    method Action update(
        Bool    running,
        Bool    retire,
        Control retiredControl,
        Bool    stall,
        Bool    redirect,
        UInt#(3) killedSlots
    );
    method PerformanceStats stats();
endinterface

module mkPerformanceCounters #(Integer redirectPenalty) (PerformanceCounters_Ifc);
    Reg#(UInt#(64)) cycles       <- mkReg(0);
    Reg#(UInt#(64)) instructions <- mkReg(0);
    Reg#(UInt#(64)) branches     <- mkReg(0);
    Reg#(UInt#(64)) loads        <- mkReg(0);
    Reg#(UInt#(64)) stores       <- mkReg(0);
    Reg#(UInt#(64)) stalls       <- mkReg(0);
    Reg#(UInt#(64)) flushCycles  <- mkReg(0);
    Reg#(UInt#(64)) redirects    <- mkReg(0);
    Reg#(UInt#(64)) flushedSlots <- mkReg(0);
    Reg#(UInt#(2))  recoveryRemaining <- mkReg(0);

    UInt#(2) penaltyVal = fromInteger(redirectPenalty);

    method Action update(
        Bool     running,
        Bool     retire,
        Control  retiredControl,
        Bool     stall,
        Bool     redirect,
        UInt#(3) killedSlots
    );
        if (running)
            cycles <= cycles + 1;

        if (retire) begin
            instructions <= instructions + 1;
            if (retiredControl.branch != BR_NONE)
                branches <= branches + 1;
            if (retiredControl.memRead)
                loads <= loads + 1;
            if (retiredControl.memWrite)
                stores <= stores + 1;
        end

        if (running && stall)
            stalls <= stalls + 1;

        if (running && (recoveryRemaining != 0))
            flushCycles <= flushCycles + 1;

        if (redirect) begin
            redirects         <= redirects + 1;
            flushedSlots      <= flushedSlots + extend(killedSlots);
            recoveryRemaining <= penaltyVal;
        end
        else if (recoveryRemaining != 0) begin
            recoveryRemaining <= recoveryRemaining - 1;
        end
    endmethod

    method PerformanceStats stats();
        return PerformanceStats {
            cycles:       cycles,
            instructions: instructions,
            branches:     branches,
            loads:        loads,
            stores:       stores,
            stalls:       stalls,
            flushCycles:  flushCycles,
            redirects:    redirects,
            flushedSlots: flushedSlots
        };
    endmethod
endmodule

endpackage
