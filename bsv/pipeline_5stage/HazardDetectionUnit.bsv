package HazardDetectionUnit;

// 5-stage load-use hazard detector.
// Holds PC and IF/ID and inserts one bubble into ID/EX when a valid load in EX
// writes a nonzero register consumed by the valid instruction in ID.

typedef struct {
    Bool stall;
    Bool pcWrite;
    Bool ifIdWrite;
    Bool idExFlush;
} HazardDecision deriving (Bits, Eq, FShow);

interface HazardDetectionUnit_Ifc;
    method HazardDecision detect(
        Bool    decodeValid,
        Bool    usesRs1,
        Bool    usesRs2,
        Bit#(5) rs1,
        Bit#(5) rs2,
        Bool    executeValid,
        Bool    executeLoad,
        Bit#(5) executeRd
    );
endinterface

function HazardDecision detectLoadUseHazard(
    Bool    decodeValid,
    Bool    usesRs1,
    Bool    usesRs2,
    Bit#(5) rs1,
    Bit#(5) rs2,
    Bool    executeValid,
    Bool    executeLoad,
    Bit#(5) executeRd
);
    Bool stall = decodeValid && executeValid && executeLoad && (executeRd != 5'd0) &&
                 ((usesRs1 && (rs1 == executeRd)) ||
                  (usesRs2 && (rs2 == executeRd)));
    return HazardDecision {
        stall:     stall,
        pcWrite:   !stall,
        ifIdWrite: !stall,
        idExFlush: stall
    };
endfunction

module mkHazardDetectionUnit (HazardDetectionUnit_Ifc);
    method HazardDecision detect(
        Bool    decodeValid,
        Bool    usesRs1,
        Bool    usesRs2,
        Bit#(5) rs1,
        Bit#(5) rs2,
        Bool    executeValid,
        Bool    executeLoad,
        Bit#(5) executeRd
    );
        return detectLoadUseHazard(decodeValid, usesRs1, usesRs2, rs1, rs2,
                                   executeValid, executeLoad, executeRd);
    endmethod
endmodule

endpackage
