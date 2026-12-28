package DesignParameters;

// Default architectural and example memory parameters for the RV32I 5-stage core.
// Override via parameterized module constructors for simulation or alternate memory maps.

Bit#(32) defaultResetPC   = 32'h0000_0000;
Bit#(32) defaultIMemBase  = 32'h0000_0000;
Bit#(32) defaultDMemBase  = 32'h0001_0000;

Integer  defaultIMemWords = 1024;  // 4 KiB (1024 x 32-bit words)
Integer  defaultDMemWords = 1024;  // 4 KiB (1024 x 32-bit words)

// Optional $readmemh / mkRegFileLoad initialization files.
// Empty string leaves memory uninitialized (no implicit image is assumed).
String   defaultIMemInitFile = "";
String   defaultDMemInitFile = "";

// Nominal taken branch/jump redirect penalty (cycles) for the 5-stage core.
Integer  defaultRedirectPenalty5Stage = 2;

endpackage
