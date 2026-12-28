# Workload sources (not assembled or executed)

All five programs are RV32I-only assembly sources. `_start` begins at IMEM base
0; `linker.ld` places initialized data at DMEM base 0x00010000. No runtime,
stack, operating system, multiplication extension, compressed instructions, or
CSR support is required. GNU-style `la` expands to supported base instructions;
relaxation and compressed encoding are disabled in the sources. Use an RV32I,
ILP32 toolchain configuration when you choose to assemble them later.

| Program | Intended observation |
| --- | --- |
| arithmetic/arithmetic.S | ALU throughput, shifts/comparisons, independent work mixed with bypass dependencies |
| branch/branch.S | Alternating outcomes, taken conditional branches and JAL redirects |
| memory/memory.S | Ordered stores/loads, byte lanes, signed/unsigned byte and halfword loads, load-use stalls |
| mixed/mixed.S | Loads, arithmetic, calls/returns through JALR, upper immediates and FENCE |
| dependency/dependency.S | Adjacent ALU chains, newest-writer priority, store-data forwarding, load-to-ALU and load-to-branch stalls, x0 writes |

They are representative performance inputs, not an ISA conformance suite. No
instruction counts, signatures, CPI values, or execution results have been
measured. Arithmetic and mixed workloads also contain control/memory operations;
workload labels describe emphasis rather than exclusive instruction classes.

Each normal path ends with ECALL. Expect the stop-and-report convention:
`trapCause=11`, followed by `halted=True` after older instructions drain. ECALL
itself does not retire. The branch workload's `unexpected` path uses EBREAK.
After halt, memory locations labeled `signature` or the final buffer words can
be inspected by your future environment. No pass/fail signatures are claimed.

For later image preparation, link text and data into separate memories. The
optional `mkRegFileLoad` memories (emitting `$readmemh` in BSC-generated Verilog)
take one 32-bit hexadecimal word per line, indexed from their own base
addresses, not ELF files or byte streams. Word bits [7:0] represent the lowest
addressed byte. Extract `.text` for instruction memory and `.data` for data
memory, preserve layout/padding, and explicitly initialize all words your
program will read. The bundled workloads use initialized `.data`; there is no
startup routine to clear `.bss`. Image-conversion/build commands and generated
images are deliberately not included or run.
