.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, dmem_base
    la   t0, target
    ori  t0, t0, 2             # bit 1 = 1 -> misaligned instruction target -> trapCause = 0
    addi ra, zero, 0x55
    jalr ra, 0(t0)             # must trap before writing ra or jumping
    sw   zero, 0(s0)           # must NOT execute
target:
    ecall
.section .data
.balign 4
dmem_base:
    .word 0x12345678
