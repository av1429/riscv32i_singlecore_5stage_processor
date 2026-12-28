package BranchComparator;

import RV32I_Types::*;

interface BranchComparator_Ifc;
    method Bool compare(BranchType branch, Bit#(32) rs1, Bit#(32) rs2);
endinterface

function Bool branchCompare(BranchType branch, Bit#(32) rs1, Bit#(32) rs2);
    Int#(32) s1 = unpack(rs1);
    Int#(32) s2 = unpack(rs2);
    case (branch)
        BR_EQ:   return (rs1 == rs2);
        BR_NE:   return (rs1 != rs2);
        BR_LT:   return (s1 < s2);
        BR_GE:   return (s1 >= s2);
        BR_LTU:  return (rs1 < rs2);
        BR_GEU:  return (rs1 >= rs2);
        default: return False;
    endcase
endfunction

module mkBranchComparator (BranchComparator_Ifc);
    method Bool compare(BranchType branch, Bit#(32) rs1, Bit#(32) rs2);
        return branchCompare(branch, rs1, rs2);
    endmethod
endmodule

endpackage
