package PipelineRegisters;

import RV32I_Types::*;

// Holds the four synchronous pipeline register boundaries for the 5-stage core:
// IF/ID, ID/EX, EX/MEM, and MEM/WB. All reset to valid=False (0) on active-low RST_N.

interface PipelineRegisters_Ifc;
    method IfIdPacket  ifId();
    method IdExPacket  idEx();
    method ExMemPacket exMem();
    method MemWbPacket memWb();

    method Action update(
        Bool        ifIdWrite,
        Bool        ifIdFlush,
        Bool        idExFlush,
        Bool        exMemFlush,
        IfIdPacket  nextIfId,
        IdExPacket  nextIdEx,
        ExMemPacket nextExMem,
        MemWbPacket nextMemWb
    );
endinterface

module mkPipelineRegisters (PipelineRegisters_Ifc);
    Reg#(IfIdPacket)  ifIdQ  <- mkReg(unpack(0));
    Reg#(IdExPacket)  idExQ  <- mkReg(unpack(0));
    Reg#(ExMemPacket) exMemQ <- mkReg(unpack(0));
    Reg#(MemWbPacket) memWbQ <- mkReg(unpack(0));

    method IfIdPacket  ifId()  = ifIdQ;
    method IdExPacket  idEx()  = idExQ;
    method ExMemPacket exMem() = exMemQ;
    method MemWbPacket memWb() = memWbQ;

    method Action update(
        Bool        ifIdWrite,
        Bool        ifIdFlush,
        Bool        idExFlush,
        Bool        exMemFlush,
        IfIdPacket  nextIfId,
        IdExPacket  nextIdEx,
        ExMemPacket nextExMem,
        MemWbPacket nextMemWb
    );
        if (ifIdFlush)      ifIdQ <= unpack(0);
        else if (ifIdWrite) ifIdQ <= nextIfId;

        idExQ  <= idExFlush  ? unpack(0) : nextIdEx;
        exMemQ <= exMemFlush ? unpack(0) : nextExMem;
        memWbQ <= nextMemWb;
    endmethod
endmodule

endpackage
