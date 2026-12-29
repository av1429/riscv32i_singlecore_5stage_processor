package DataMemory;

import RegFile::*;

// Zero-wait little-endian data memory backed by BSV RegFile.
// Combinational reads and synchronous byte-enabled writes.
// Word-indexed hex initialization via mkRegFileLoad ($readmemh in Verilog).
// Reset does not clear memory contents. Out-of-range reads return 0; writes are ignored.

interface DataMemory_Ifc;
    method Bit#(32) read(Bool request, Bool writeEn, Bit#(32) address);
    method Bit#(32) readWordDebug(Bit#(32) address);
    method Action   write(Bool request, Bool writeEn, Bit#(32) address,
                          Bit#(32) writeWord, Bit#(4) byteEnable);
endinterface

module mkDataMemory #(
    Integer  words,
    Bit#(32) baseAddress,
    String   initFile
) (DataMemory_Ifc);

    RegFile#(Bit#(32), Bit#(32)) mem <- (initFile == "")
        ? mkRegFile(0, fromInteger(words - 1))
        : mkRegFileLoad(initFile, 0, fromInteger(words - 1));

    function Bool isInRange(Bit#(32) address);
        Bit#(32) wordIndex = (address - baseAddress) >> 2;
        return (address >= baseAddress) && (wordIndex < fromInteger(words));
    endfunction

    method Bit#(32) read(Bool request, Bool writeEn, Bit#(32) address);
        Bit#(32) wordIndex = (address - baseAddress) >> 2;
        Bool inRange = isInRange(address);
        Bit#(32) safeIndex = (request && !writeEn && inRange) ? wordIndex : 32'd0;
        if (request && !writeEn && inRange)
            return mem.sub(safeIndex);
        else
            return 32'd0;
    endmethod

    method Bit#(32) readWordDebug(Bit#(32) address);
        Bit#(32) wordIndex = (address - baseAddress) >> 2;
        Bool inRange = isInRange(address);
        Bit#(32) safeIndex = inRange ? wordIndex : 32'd0;
        if (inRange)
            return mem.sub(safeIndex);
        else
            return 32'd0;
    endmethod

    method Action write(Bool request, Bool writeEn, Bit#(32) address,
                        Bit#(32) writeWord, Bit#(4) byteEnable);
        Bit#(32) wordIndex = (address - baseAddress) >> 2;
        Bool inRange = isInRange(address);
        Bit#(32) safeIndex = (request && writeEn && inRange) ? wordIndex : 32'd0;
        if (request && writeEn && inRange) begin
            Bit#(32) oldWord = mem.sub(safeIndex);
            Bit#(32) mask = {
                (byteEnable[3] == 1'b1) ? 8'hFF : 8'h00,
                (byteEnable[2] == 1'b1) ? 8'hFF : 8'h00,
                (byteEnable[1] == 1'b1) ? 8'hFF : 8'h00,
                (byteEnable[0] == 1'b1) ? 8'hFF : 8'h00
            };
            Bit#(32) newWord = (oldWord & ~mask) | (writeWord & mask);
            mem.upd(wordIndex, newWord);
        end
    endmethod
endmodule

endpackage
