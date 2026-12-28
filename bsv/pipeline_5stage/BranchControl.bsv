package BranchControl;

import RV32I_Types::*;
import BranchComparator::*;

interface BranchControl_Ifc;
    method BranchResult evaluate(
        Bool     valid,
        Control  control,
        Bit#(32) pc,
        Bit#(32) immediate,
        Bit#(32) rs1,
        Bit#(32) rs2,
        Bit#(32) aluResult
    );
endinterface

function BranchResult evaluateBranch(
    Bool     valid,
    Control  control,
    Bit#(32) pc,
    Bit#(32) immediate,
    Bit#(32) rs1,
    Bit#(32) rs2,
    Bit#(32) aluResult
);
    Bool cond   = branchCompare(control.branch, rs1, rs2);
    Bool taken  = valid && (cond || control.jal || control.jalr);
    Bit#(32) target = control.jalr ? (aluResult & 32'hFFFF_FFFE) : (pc + immediate);
    return BranchResult {
        taken:  taken,
        target: target
    };
endfunction

module mkBranchControl (BranchControl_Ifc);
    method BranchResult evaluate(
        Bool     valid,
        Control  control,
        Bit#(32) pc,
        Bit#(32) immediate,
        Bit#(32) rs1,
        Bit#(32) rs2,
        Bit#(32) aluResult
    );
        return evaluateBranch(valid, control, pc, immediate, rs1, rs2, aluResult);
    endmethod
endmodule

endpackage
