package ControlUnit;

import RV32I_Types::*;

interface ControlUnit_Ifc;
    method Control decode(DecodedFields fields);
endinterface

function Control decodeControl(DecodedFields fields);
    Control c = defaultControl();
    Bit#(10) f7f3 = {fields.funct7, fields.funct3};

    if (fields.opcode == opcodeOp) begin
        c.usesRs1  = True;
        c.usesRs2  = True;
        c.regWrite = True;
        case (f7f3)
            10'b0000000_000: begin c.illegal = False; c.aluOp = ALU_ADD;  end
            10'b0100000_000: begin c.illegal = False; c.aluOp = ALU_SUB;  end
            10'b0000000_001: begin c.illegal = False; c.aluOp = ALU_SLL;  end
            10'b0000000_010: begin c.illegal = False; c.aluOp = ALU_SLT;  end
            10'b0000000_011: begin c.illegal = False; c.aluOp = ALU_SLTU; end
            10'b0000000_100: begin c.illegal = False; c.aluOp = ALU_XOR;  end
            10'b0000000_101: begin c.illegal = False; c.aluOp = ALU_SRL;  end
            10'b0100000_101: begin c.illegal = False; c.aluOp = ALU_SRA;  end
            10'b0000000_110: begin c.illegal = False; c.aluOp = ALU_OR;   end
            10'b0000000_111: begin c.illegal = False; c.aluOp = ALU_AND;  end
            default:         c.illegal = True;
        endcase
    end
    else if (fields.opcode == opcodeOpImm) begin
        c.usesRs1    = True;
        c.regWrite   = True;
        c.bImmediate = True;
        c.illegal    = False;
        case (fields.funct3)
            3'b000: c.aluOp = ALU_ADD;
            3'b010: c.aluOp = ALU_SLT;
            3'b011: c.aluOp = ALU_SLTU;
            3'b100: c.aluOp = ALU_XOR;
            3'b110: c.aluOp = ALU_OR;
            3'b111: c.aluOp = ALU_AND;
            3'b001: begin
                c.aluOp   = ALU_SLL;
                c.illegal = (fields.funct7 != 7'b0000000);
            end
            3'b101: begin
                if (fields.funct7 == 7'b0000000)      c.aluOp   = ALU_SRL;
                else if (fields.funct7 == 7'b0100000) c.aluOp   = ALU_SRA;
                else                                  c.illegal = True;
            end
            default: c.illegal = True;
        endcase
    end
    else if (fields.opcode == opcodeLoad) begin
        c.usesRs1    = True;
        c.regWrite   = True;
        c.bImmediate = True;
        c.memRead    = True;
        c.memFunct3  = fields.funct3;
        c.wbSelect   = WB_LOAD;
        case (fields.funct3)
            3'b000, 3'b001, 3'b010, 3'b100, 3'b101: c.illegal = False;
            default:                                c.illegal = True;
        endcase
    end
    else if (fields.opcode == opcodeStore) begin
        c.usesRs1    = True;
        c.usesRs2    = True;
        c.bImmediate = True;
        c.memWrite   = True;
        c.memFunct3  = fields.funct3;
        case (fields.funct3)
            3'b000, 3'b001, 3'b010: c.illegal = False;
            default:                c.illegal = True;
        endcase
    end
    else if (fields.opcode == opcodeBranch) begin
        c.usesRs1 = True;
        c.usesRs2 = True;
        c.illegal = False;
        case (fields.funct3)
            3'b000:  c.branch  = BR_EQ;
            3'b001:  c.branch  = BR_NE;
            3'b100:  c.branch  = BR_LT;
            3'b101:  c.branch  = BR_GE;
            3'b110:  c.branch  = BR_LTU;
            3'b111:  c.branch  = BR_GEU;
            default: c.illegal = True;
        endcase
    end
    else if (fields.opcode == opcodeJal) begin
        c.illegal  = False;
        c.regWrite = True;
        c.jal      = True;
        c.wbSelect = WB_PC4;
    end
    else if (fields.opcode == opcodeJalr) begin
        c.illegal    = (fields.funct3 != 3'b000);
        c.usesRs1    = True;
        c.regWrite   = True;
        c.bImmediate = True;
        c.jalr       = True;
        c.wbSelect   = WB_PC4;
    end
    else if (fields.opcode == opcodeLui) begin
        c.illegal    = False;
        c.regWrite   = True;
        c.aSelect    = A_ZERO;
        c.bImmediate = True;
    end
    else if (fields.opcode == opcodeAuipc) begin
        c.illegal    = False;
        c.regWrite   = True;
        c.aSelect    = A_PC;
        c.bImmediate = True;
    end
    else if (fields.opcode == opcodeMiscMem) begin
        // Base FENCE: reserved fm and rs1/rd fields are ignored as an ordering fence.
        c.illegal = (fields.funct3 != 3'b000);
        c.fence   = (fields.funct3 == 3'b000);
    end
    else if (fields.opcode == opcodeSystem) begin
        if ((fields.funct3 == 3'b000) && (fields.rs1 == 5'b0) && (fields.rd == 5'b0)) begin
            if (fields.funct12 == 12'h000) begin
                c.illegal = False;
                c.ecall   = True;
            end
            else if (fields.funct12 == 12'h001) begin
                c.illegal = False;
                c.ebreak  = True;
            end
        end
    end

    // Invalid encodings can never produce architectural side effects.
    Control result = c;
    if (c.illegal) begin
        result = bubbleControl();
        result.illegal = True;
    end
    return result;
endfunction

module mkControlUnit (ControlUnit_Ifc);
    method Control decode(DecodedFields fields);
        return decodeControl(fields);
    endmethod
endmodule

endpackage
