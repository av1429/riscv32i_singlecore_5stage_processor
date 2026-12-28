package ExceptionUnit;

import RV32I_Types::*;

interface ExceptionUnit_Ifc;
    method ExceptionInfo check(
        Bool     valid,
        Bit#(32) pc,
        Bit#(32) instruction,
        Control  control,
        Bool     taken,
        Bit#(32) target,
        Bit#(32) address
    );
endinterface

function ExceptionInfo checkExceptions(
    Bool     valid,
    Bit#(32) pc,
    Bit#(32) instruction,
    Control  control,
    Bool     taken,
    Bit#(32) target,
    Bit#(32) address
);
    ExceptionInfo info = ExceptionInfo { fault: False, cause: 32'd0, value: 32'd0 };
    if (valid) begin
        if (pc[1:0] != 2'b00)
            info = ExceptionInfo { fault: True, cause: 32'd0,  value: pc };
        else if (control.illegal)
            info = ExceptionInfo { fault: True, cause: 32'd2,  value: instruction };
        else if (control.ecall)
            info = ExceptionInfo { fault: True, cause: 32'd11, value: 32'd0 };
        else if (control.ebreak)
            info = ExceptionInfo { fault: True, cause: 32'd3,  value: pc };
        else if (taken && (target[1:0] != 2'b00))
            info = ExceptionInfo { fault: True, cause: 32'd0,  value: target };
        else if ((control.memRead || control.memWrite) &&
                 memoryMisaligned(control.memFunct3, address))
            info = ExceptionInfo {
                fault: True,
                cause: control.memWrite ? 32'd6 : 32'd4,
                value: address
            };
    end
    return info;
endfunction

module mkExceptionUnit (ExceptionUnit_Ifc);
    method ExceptionInfo check(
        Bool     valid,
        Bit#(32) pc,
        Bit#(32) instruction,
        Control  control,
        Bool     taken,
        Bit#(32) target,
        Bit#(32) address
    );
        return checkExceptions(valid, pc, instruction, control, taken, target, address);
    endmethod
endmodule

endpackage
