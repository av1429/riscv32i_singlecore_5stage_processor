package InstructionMemory;

import RegFile::*;

// Combinational zero-wait instruction memory backed by BSV RegFile.
// Word-indexed hex initialization via mkRegFileLoad ($readmemh in Verilog).
// Empty initFile leaves contents unspecified (no default image is assumed).
// Out-of-range reads return 32'h0000_0000 (which decodes as illegal instruction).

interface InstructionMemory_Ifc;
    method Bit#(32) read(Bool request, Bit#(32) address);
endinterface

module mkInstructionMemory #(
    Integer  words,
    Bit#(32) baseAddress,
    String   initFile
) (InstructionMemory_Ifc);

    RegFile#(Bit#(32), Bit#(32)) mem <- (initFile == "")
        ? mkRegFile(0, fromInteger(words - 1))
        : mkRegFileLoad(initFile, 0, fromInteger(words - 1));

    method Bit#(32) read(Bool request, Bit#(32) address);
        Bit#(32) wordIndex = (address - baseAddress) >> 2;
        Bool inRange = (address >= baseAddress) && (wordIndex < fromInteger(words));
        Bit#(32) safeIndex = inRange ? wordIndex : 32'd0;
        if (request && inRange)
            return mem.sub(safeIndex);
        else
            return 32'h0000_0000;
    endmethod
endmodule

endpackage
