.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    addi t0, zero, 256
    addi t1, zero, 7
    addi t2, zero, 13
    addi s0, zero, 1
    addi s1, zero, 3
loop:
    add  t3, t1, t2
    xor  t4, s0, s1
    sub  t5, t2, t1
    sll  s2, s0, t1
    srl  s3, t4, s1
    sra  s4, t5, s0
    slt  s5, t1, t2
    sltu s6, s1, s0
    or   s0, t3, t4
    and  s1, t5, t3
    addi t1, t1, 1
    xori t2, t2, 37
    addi t0, t0, -1
    bne  t0, zero, loop
    la   t6, signature
    sw   s0, 0(t6)
    sw   s1, 4(t6)
    sw   s4, 8(t6)
    fence rw, rw
    ecall
.section .data
.balign 4
signature:
    .word 0, 0, 0
