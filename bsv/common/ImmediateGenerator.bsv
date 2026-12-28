package ImmediateGenerator;

import RV32I_Types::*;

interface ImmediateGenerator_Ifc;
    method Bit#(32) generateImm(Bit#(32) instruction);
endinterface

function Bit#(32) generateImmediate(Bit#(32) instruction);
    Bit#(7) opcode = instruction[6:0];
    if (opcode == opcodeOpImm || opcode == opcodeLoad || opcode == opcodeJalr)
        return signExtend(instruction[31:20]);
    else if (opcode == opcodeStore)
        return signExtend({instruction[31:25], instruction[11:7]});
    else if (opcode == opcodeBranch)
        return signExtend({instruction[31], instruction[7], instruction[30:25], instruction[11:8], 1'b0});
    else if (opcode == opcodeLui || opcode == opcodeAuipc)
        return {instruction[31:12], 12'b0};
    else if (opcode == opcodeJal)
        return signExtend({instruction[31], instruction[19:12], instruction[20], instruction[30:21], 1'b0});
    else
        return 32'b0;
endfunction

module mkImmediateGenerator (ImmediateGenerator_Ifc);
    method Bit#(32) generateImm(Bit#(32) instruction);
        return generateImmediate(instruction);
    endmethod
endmodule

endpackage
