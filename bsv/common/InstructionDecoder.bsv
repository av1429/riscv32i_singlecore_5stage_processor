package InstructionDecoder;

import RV32I_Types::*;

interface InstructionDecoder_Ifc;
    method DecodedFields decode(Bit#(32) instruction);
endinterface

function DecodedFields decodeFields(Bit#(32) instruction);
    return DecodedFields {
        opcode:  instruction[6:0],
        rd:      instruction[11:7],
        funct3:  instruction[14:12],
        rs1:     instruction[19:15],
        rs2:     instruction[24:20],
        funct7:  instruction[31:25],
        funct12: instruction[31:20]
    };
endfunction

module mkInstructionDecoder (InstructionDecoder_Ifc);
    method DecodedFields decode(Bit#(32) instruction);
        return decodeFields(instruction);
    endmethod
endmodule

endpackage
