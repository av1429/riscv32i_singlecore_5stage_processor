package DecodeStage;

import RV32I_Types::*;
import InstructionDecoder::*;
import ImmediateGenerator::*;
import ControlUnit::*;

interface DecodeStage_Ifc;
    method Bit#(5)    rs1Index(IfIdPacket fetch);
    method Bit#(5)    rs2Index(IfIdPacket fetch);
    method IdExPacket decode(IfIdPacket fetch, Bit#(32) rs1Value, Bit#(32) rs2Value);
endinterface

function IdExPacket decodePacket(IfIdPacket fetch, Bit#(32) rs1Value, Bit#(32) rs2Value);
    DecodedFields fields = decodeFields(fetch.instruction);
    Bit#(32) imm         = generateImmediate(fetch.instruction);
    Control ctrl         = decodeControl(fields);
    return IdExPacket {
        valid:       fetch.valid,
        pc:          fetch.pc,
        instruction: fetch.instruction,
        rs1:         fields.rs1,
        rs2:         fields.rs2,
        rd:          fields.rd,
        rs1Value:    rs1Value,
        rs2Value:    rs2Value,
        immediate:   imm,
        control:     ctrl
    };
endfunction

module mkDecodeStage (DecodeStage_Ifc);
    method Bit#(5) rs1Index(IfIdPacket fetch);
        return decodeFields(fetch.instruction).rs1;
    endmethod

    method Bit#(5) rs2Index(IfIdPacket fetch);
        return decodeFields(fetch.instruction).rs2;
    endmethod

    method IdExPacket decode(IfIdPacket fetch, Bit#(32) rs1Value, Bit#(32) rs2Value);
        return decodePacket(fetch, rs1Value, rs2Value);
    endmethod
endmodule

endpackage
