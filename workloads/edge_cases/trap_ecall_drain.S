.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, dmem_base
    lui  t0, 0x12345
    addi t0, t0, 0x678         # 0x12345678
    sw   t0, 0(s0)             # immediately before ECALL -> must drain & commit!
    ecall                      # trapCause = 11, must NOT retire
    sw   zero, 0(s0)           # must NOT execute
.section .data
.balign 4
dmem_base:
    .word 0xDEADBEEF
