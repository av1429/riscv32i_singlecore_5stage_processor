package RegisterFile;

import Vector::*;

// 31 writable architectural registers (x1..x31); x0 is hardwired to zero.
// Synchronous active-low reset clears x1..x31 to 0.
// Explicit WB-to-ID bypass methods avoid dependence on register edge ordering.

interface RegisterFile_Ifc;
    method Bit#(32) readRs1(Bit#(5) rs1);
    method Bit#(32) readRs2(Bit#(5) rs2);
    method Bit#(32) readRs1Bypass(Bit#(5) rs1, Bool wbWriteEn, Bit#(5) wbRd, Bit#(32) wbValue);
    method Bit#(32) readRs2Bypass(Bit#(5) rs2, Bool wbWriteEn, Bit#(5) wbRd, Bit#(32) wbValue);
    method Action   write(Bit#(5) rd, Bit#(32) value);
endinterface

module mkRegisterFile (RegisterFile_Ifc);
    Vector#(31, Reg#(Bit#(32))) regs <- replicateM(mkReg(32'd0));

    function Bit#(32) readRaw(Bit#(5) idx);
        if (idx == 5'd0) return 32'd0;
        else             return regs[idx - 5'd1];
    endfunction

    function Bit#(32) readWithBypass(Bit#(5) idx, Bool wbWriteEn, Bit#(5) wbRd, Bit#(32) wbValue);
        if (idx == 5'd0)                          return 32'd0;
        else if (wbWriteEn && (wbRd == idx))      return wbValue;
        else                                      return regs[idx - 5'd1];
    endfunction

    method Bit#(32) readRs1(Bit#(5) rs1);
        return readRaw(rs1);
    endmethod

    method Bit#(32) readRs2(Bit#(5) rs2);
        return readRaw(rs2);
    endmethod

    method Bit#(32) readRs1Bypass(Bit#(5) rs1, Bool wbWriteEn, Bit#(5) wbRd, Bit#(32) wbValue);
        return readWithBypass(rs1, wbWriteEn, wbRd, wbValue);
    endmethod

    method Bit#(32) readRs2Bypass(Bit#(5) rs2, Bool wbWriteEn, Bit#(5) wbRd, Bit#(32) wbValue);
        return readWithBypass(rs2, wbWriteEn, wbRd, wbValue);
    endmethod

    method Action write(Bit#(5) rd, Bit#(32) value);
        if (rd != 5'd0)
            regs[rd - 5'd1] <= value;
    endmethod
endmodule

endpackage
