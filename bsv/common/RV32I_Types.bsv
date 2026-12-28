package RV32I_Types;

// Shared RV32I constants, enumerations, pipeline packet structs,
// status/performance structs, and alignment helper.

Bit#(32) rv32iNOP = 32'h0000_0013;

// Opcodes
Bit#(7) opcodeOp      = 7'b0110011;
Bit#(7) opcodeOpImm   = 7'b0010011;
Bit#(7) opcodeLoad    = 7'b0000011;
Bit#(7) opcodeStore   = 7'b0100011;
Bit#(7) opcodeBranch  = 7'b1100011;
Bit#(7) opcodeJal     = 7'b1101111;
Bit#(7) opcodeJalr    = 7'b1100111;
Bit#(7) opcodeLui     = 7'b0110111;
Bit#(7) opcodeAuipc   = 7'b0010111;
Bit#(7) opcodeMiscMem = 7'b0001111;
Bit#(7) opcodeSystem  = 7'b1110011;

typedef enum {
    ALU_ADD,
    ALU_SUB,
    ALU_SLL,
    ALU_SLT,
    ALU_SLTU,
    ALU_XOR,
    ALU_SRL,
    ALU_SRA,
    ALU_OR,
    ALU_AND
} AluOp deriving (Bits, Eq, FShow);

typedef enum {
    A_RS1,
    A_PC,
    A_ZERO
} ASelect deriving (Bits, Eq, FShow);

typedef enum {
    WB_ALU,
    WB_LOAD,
    WB_PC4
} WbSelect deriving (Bits, Eq, FShow);

typedef enum {
    BR_NONE,
    BR_EQ,
    BR_NE,
    BR_LT,
    BR_GE,
    BR_LTU,
    BR_GEU
} BranchType deriving (Bits, Eq, FShow);

typedef enum {
    FWD_REG = 2'b00,
    FWD_WB  = 2'b01,
    FWD_MEM = 2'b10
} ForwardSel deriving (Bits, Eq, FShow);

typedef struct {
    Bool       illegal;
    Bool       usesRs1;
    Bool       usesRs2;
    Bool       regWrite;
    Bool       memRead;
    Bool       memWrite;
    Bit#(3)    memFunct3;
    AluOp      aluOp;
    ASelect    aSelect;
    Bool       bImmediate;
    WbSelect   wbSelect;
    BranchType branch;
    Bool       jal;
    Bool       jalr;
    Bool       fence;
    Bool       ecall;
    Bool       ebreak;
} Control deriving (Bits, Eq, FShow);

function Control defaultControl();
    return Control {
        illegal:    True,
        usesRs1:    False,
        usesRs2:    False,
        regWrite:   False,
        memRead:    False,
        memWrite:   False,
        memFunct3:  3'b000,
        aluOp:      ALU_ADD,
        aSelect:    A_RS1,
        bImmediate: False,
        wbSelect:   WB_ALU,
        branch:     BR_NONE,
        jal:        False,
        jalr:       False,
        fence:      False,
        ecall:      False,
        ebreak:     False
    };
endfunction

function Control bubbleControl();
    return unpack(0);
endfunction

typedef struct {
    Bool     valid;
    Bit#(32) pc;
    Bit#(32) instruction;
} IfIdPacket deriving (Bits, Eq, FShow);

typedef struct {
    Bool     valid;
    Bit#(32) pc;
    Bit#(32) instruction;
    Bit#(5)  rs1;
    Bit#(5)  rs2;
    Bit#(5)  rd;
    Bit#(32) rs1Value;
    Bit#(32) rs2Value;
    Bit#(32) immediate;
    Control  control;
} IdExPacket deriving (Bits, Eq, FShow);

typedef struct {
    Bool     valid;
    Bit#(32) pc;
    Bit#(32) instruction;
    Bit#(5)  rd;
    Bit#(32) result;
    Bit#(32) storeValue;
    Control  control;
} ExMemPacket deriving (Bits, Eq, FShow);

typedef struct {
    Bool     valid;
    Bit#(32) pc;
    Bit#(32) instruction;
    Bit#(5)  rd;
    Bit#(32) value;
    Control  control;
} MemWbPacket deriving (Bits, Eq, FShow);

typedef struct {
    Bit#(7)  opcode;
    Bit#(5)  rd;
    Bit#(3)  funct3;
    Bit#(5)  rs1;
    Bit#(5)  rs2;
    Bit#(7)  funct7;
    Bit#(12) funct12;
} DecodedFields deriving (Bits, Eq, FShow);

typedef struct {
    Bool     fault;
    Bit#(32) cause;
    Bit#(32) value;
} ExceptionInfo deriving (Bits, Eq, FShow);

typedef struct {
    Bool     taken;
    Bit#(32) target;
} BranchResult deriving (Bits, Eq, FShow);

typedef struct {
    Bool     request;
    Bool     write;
    Bit#(32) address;
    Bit#(32) writeWord;
    Bit#(4)  byteEnable;
} MemRequest deriving (Bits, Eq, FShow);

typedef struct {
    UInt#(64) cycles;
    UInt#(64) instructions;
    UInt#(64) branches;
    UInt#(64) loads;
    UInt#(64) stores;
    UInt#(64) stalls;
    UInt#(64) flushCycles;
    UInt#(64) redirects;
    UInt#(64) flushedSlots;
} PerformanceStats deriving (Bits, Eq, FShow);

typedef struct {
    Bool             trapValid;
    Bool             halted;
    Bit#(32)         trapPc;
    Bit#(32)         trapCause;
    Bit#(32)         trapValue;
    Bool             retireValid;
    Bit#(32)         retirePc;
    Bit#(32)         retireInstruction;
    Bool             retireRdWrite;
    Bit#(5)          retireRd;
    Bit#(32)         retireValue;
    PerformanceStats performance;
} CoreStatus deriving (Bits, Eq, FShow);

// Natural alignment check for loads/stores.
// Unsupported access sizes are rejected during decode and also flagged here.
function Bool memoryMisaligned(Bit#(3) funct3, Bit#(32) address);
    case (funct3[1:0])
        2'b00:   return False;
        2'b01:   return (address[0] == 1'b1);
        2'b10:   return (address[1:0] != 2'b00);
        default: return True;
    endcase
endfunction

endpackage
