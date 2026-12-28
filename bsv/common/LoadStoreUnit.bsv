package LoadStoreUnit;

typedef struct {
    Bit#(32) wordAddress;
    Bit#(4)  byteEnable;
    Bit#(32) writeWord;
    Bit#(32) loadValue;
} LsuResult deriving (Bits, Eq, FShow);

interface LoadStoreUnit_Ifc;
    method LsuResult format(Bit#(32) address, Bit#(3) funct3, Bit#(32) storeValue, Bit#(32) readWord);
endinterface

function LsuResult lsuFormat(
    Bit#(32) address,
    Bit#(3)  funct3,
    Bit#(32) storeValue,
    Bit#(32) readWord
);
    Bit#(32) wordAddress = {address[31:2], 2'b00};
    Bit#(5)  bitOffset   = {address[1:0], 3'b000};
    Bit#(32) writeWord   = storeValue << bitOffset;
    Bit#(32) shiftedRead = readWord >> bitOffset;

    Bit#(4) byteEnable;
    case (funct3[1:0])
        2'b00:   byteEnable = 4'b0001 << address[1:0];
        2'b01:   byteEnable = 4'b0011 << address[1:0];
        2'b10:   byteEnable = 4'b1111;
        default: byteEnable = 4'b0000;
    endcase

    Bit#(32) loadValue;
    case (funct3)
        3'b000:  loadValue = signExtend(shiftedRead[7:0]);   // LB
        3'b001:  loadValue = signExtend(shiftedRead[15:0]);  // LH
        3'b010:  loadValue = shiftedRead;                    // LW
        3'b100:  loadValue = zeroExtend(shiftedRead[7:0]);   // LBU
        3'b101:  loadValue = zeroExtend(shiftedRead[15:0]);  // LHU
        default: loadValue = 32'd0;
    endcase

    return LsuResult {
        wordAddress: wordAddress,
        byteEnable:  byteEnable,
        writeWord:   writeWord,
        loadValue:   loadValue
    };
endfunction

module mkLoadStoreUnit (LoadStoreUnit_Ifc);
    method LsuResult format(Bit#(32) address, Bit#(3) funct3, Bit#(32) storeValue, Bit#(32) readWord);
        return lsuFormat(address, funct3, storeValue, readWord);
    endmethod
endmodule

endpackage
