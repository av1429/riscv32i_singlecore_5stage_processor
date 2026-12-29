.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, dmem_base
    addi t0, zero, 0x123
    sw   t0, 0(s0)             # must complete before trap
    lw   t1, 2(s0)             # misaligned LW (addr % 4 == 2) -> trapCause = 4
    sw   zero, 0(s0)           # must NOT execute
    ecall
.section .data
.balign 4
dmem_base:
    .word 0
