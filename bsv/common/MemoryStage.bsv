package MemoryStage;

import RV32I_Types::*;
import LoadStoreUnit::*;

typedef struct {
    MemRequest  memReq;
    MemWbPacket writeback;
} MemoryStageResult deriving (Bits, Eq, FShow);

interface MemoryStage_Ifc;
    method MemoryStageResult evaluate(ExMemPacket pipeline, Bit#(32) readWord);
endinterface

function MemoryStageResult memoryStageEvaluate(ExMemPacket pipeline, Bit#(32) readWord);
    LsuResult lsu = lsuFormat(
        pipeline.result,
        pipeline.control.memFunct3,
        pipeline.storeValue,
        readWord
    );
    Bool req = pipeline.valid && (pipeline.control.memRead || pipeline.control.memWrite);
    Bool wr  = req && pipeline.control.memWrite;

    MemRequest memReq = MemRequest {
        request:    req,
        write:      wr,
        address:    lsu.wordAddress,
        writeWord:  lsu.writeWord,
        byteEnable: lsu.byteEnable
    };

    MemWbPacket wb = MemWbPacket {
        valid:       pipeline.valid,
        pc:          pipeline.pc,
        instruction: pipeline.instruction,
        rd:          pipeline.rd,
        value:       pipeline.control.memRead ? lsu.loadValue : pipeline.result,
        control:     pipeline.control
    };

    return MemoryStageResult {
        memReq:    memReq,
        writeback: wb
    };
endfunction

module mkMemoryStage (MemoryStage_Ifc);
    method MemoryStageResult evaluate(ExMemPacket pipeline, Bit#(32) readWord);
        return memoryStageEvaluate(pipeline, readWord);
    endmethod
endmodule

endpackage
