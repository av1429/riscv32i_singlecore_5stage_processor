package ALU;

import RV32I_Types::*;

interface ALU_Ifc;
    method Bit#(32) compute(Bit#(32) operandA, Bit#(32) operandB, AluOp operation);
endinterface

function Bit#(32) aluCompute(Bit#(32) operandA, Bit#(32) operandB, AluOp operation);
    Bit#(5) shamt = operandB[4:0];
    Int#(32) signedA = unpack(operandA);
    Int#(32) signedB = unpack(operandB);
    case (operation)
        ALU_ADD:  return operandA + operandB;
        ALU_SUB:  return operandA - operandB;
        ALU_SLL:  return operandA << shamt;
        ALU_SLT:  return (signedA < signedB) ? 32'd1 : 32'd0;
        ALU_SLTU: return (operandA < operandB) ? 32'd1 : 32'd0;
        ALU_XOR:  return operandA ^ operandB;
        ALU_SRL:  return operandA >> shamt;
        ALU_SRA:  return pack(signedA >> shamt);
        ALU_OR:   return operandA | operandB;
        ALU_AND:  return operandA & operandB;
        default:  return 32'd0;
    endcase
endfunction

module mkALU (ALU_Ifc);
    method Bit#(32) compute(Bit#(32) operandA, Bit#(32) operandB, AluOp operation);
        return aluCompute(operandA, operandB, operation);
    endmethod
endmodule

endpackage
