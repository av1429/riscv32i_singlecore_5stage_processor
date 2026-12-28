package ForwardingUnit;

import RV32I_Types::*;

// 5-stage EX operand forwarding selector.
// Priority:
//   1. Nearest producer in EX/MEM (if writing, valid, nonzero rd matches used rsN):
//      - non-load: forward EX/MEM result (FWD_MEM)
//      - load:     block older WB match (FWD_REG); never forward load's address
//   2. Older producer in MEM/WB (if writing, valid, nonzero rd matches used rsN): FWD_WB
//   3. Otherwise: captured register value (FWD_REG)

typedef struct {
    ForwardSel rs1Select;
    ForwardSel rs2Select;
} ForwardSelects deriving (Bits, Eq, FShow);

interface ForwardingUnit_Ifc;
    method ForwardSelects select(
        Bit#(5) rs1,
        Bit#(5) rs2,
        Bool    usesRs1,
        Bool    usesRs2,
        Bool    memValid,
        Bool    memRegWrite,
        Bool    memLoad,
        Bit#(5) memRd,
        Bool    wbValid,
        Bool    wbRegWrite,
        Bit#(5) wbRd
    );
endinterface

function ForwardSel selectOneSource(
    Bool    usesSource,
    Bit#(5) source,
    Bool    memValid,
    Bool    memRegWrite,
    Bool    memLoad,
    Bit#(5) memRd,
    Bool    wbValid,
    Bool    wbRegWrite,
    Bit#(5) wbRd
);
    ForwardSel sel = FWD_REG;
    if (usesSource && (source != 5'd0)) begin
        if (memValid && memRegWrite && (memRd == source))
            sel = memLoad ? FWD_REG : FWD_MEM;
        else if (wbValid && wbRegWrite && (wbRd == source))
            sel = FWD_WB;
    end
    return sel;
endfunction

function ForwardSelects computeForwardSelects(
    Bit#(5) rs1,
    Bit#(5) rs2,
    Bool    usesRs1,
    Bool    usesRs2,
    Bool    memValid,
    Bool    memRegWrite,
    Bool    memLoad,
    Bit#(5) memRd,
    Bool    wbValid,
    Bool    wbRegWrite,
    Bit#(5) wbRd
);
    return ForwardSelects {
        rs1Select: selectOneSource(usesRs1, rs1, memValid, memRegWrite, memLoad, memRd,
                                   wbValid, wbRegWrite, wbRd),
        rs2Select: selectOneSource(usesRs2, rs2, memValid, memRegWrite, memLoad, memRd,
                                   wbValid, wbRegWrite, wbRd)
    };
endfunction

module mkForwardingUnit (ForwardingUnit_Ifc);
    method ForwardSelects select(
        Bit#(5) rs1,
        Bit#(5) rs2,
        Bool    usesRs1,
        Bool    usesRs2,
        Bool    memValid,
        Bool    memRegWrite,
        Bool    memLoad,
        Bit#(5) memRd,
        Bool    wbValid,
        Bool    wbRegWrite,
        Bit#(5) wbRd
    );
        return computeForwardSelects(rs1, rs2, usesRs1, usesRs2,
                                     memValid, memRegWrite, memLoad, memRd,
                                     wbValid, wbRegWrite, wbRd);
    endmethod
endmodule

endpackage
