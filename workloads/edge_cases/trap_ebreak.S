.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, dmem_base
    addi t0, zero, 0x456
    sw   t0, 0(s0)             # must commit before trap
    ebreak                     # trapCause = 3
    sw   zero, 0(s0)           # must NOT execute
    ecall
.section .data
.balign 4
dmem_base:
    .word 0
