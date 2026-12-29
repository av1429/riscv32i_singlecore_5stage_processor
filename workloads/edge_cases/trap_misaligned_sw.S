.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, dmem_base
    addi t0, zero, 0x123
    sw   t0, 0(s0)             # must complete before trap
    sw   t0, 1(s0)             # misaligned SW (addr % 4 == 1) -> trapCause = 6
    ecall
.section .data
.balign 4
dmem_base:
    .word 0
