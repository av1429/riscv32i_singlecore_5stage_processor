package ForwardingMux;

import RV32I_Types::*;

interface ForwardingMux_Ifc;
    method Bit#(32) select(ForwardSel sel, Bit#(32) regValue, Bit#(32) memValue, Bit#(32) wbValue);
endinterface

function Bit#(32) forwardingMuxSelect(
    ForwardSel sel,
    Bit#(32)   regValue,
    Bit#(32)   memValue,
    Bit#(32)   wbValue
);
    case (sel)
        FWD_MEM: return memValue;
        FWD_WB:  return wbValue;
        default: return regValue;
    endcase
endfunction

module mkForwardingMux (ForwardingMux_Ifc);
    method Bit#(32) select(ForwardSel sel, Bit#(32) regValue, Bit#(32) memValue, Bit#(32) wbValue);
        return forwardingMuxSelect(sel, regValue, memValue, wbValue);
    endmethod
endmodule

endpackage
