.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, value
    addi s1, zero, 128
loop:
    lw   t0, 0(s0)
    addi t1, t0, 1
    add  t2, t1, t0
    xor  t3, t2, t1
    sub  t4, t3, t2
    addi t4, t4, 7
    add  t5, t4, t4
    sw   t5, 0(s0)
    lw   t6, 0(s0)
    beq  t6, zero, zero_case
    addi s2, t6, 1
    jal  zero, continuation
zero_case:
    addi s2, zero, 1
continuation:
    addi zero, t5, 123
    addi s1, s1, -1
    bge  s1, s2, skip_xor
    xor  s2, s2, t5
skip_xor:
    bne  s1, zero, loop
    sw   s2, 4(s0)
    ecall
.section .data
.balign 4
value:
    .word 5, 0
