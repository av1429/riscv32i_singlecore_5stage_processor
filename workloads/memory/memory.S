.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   t0, buffer
    addi t1, zero, 128
    addi s0, zero, 0
loop:
    sw   t1, 0(t0)
    lw   t2, 0(t0)
    add  s0, s0, t2
    sb   t1, 4(t0)
    lbu  t3, 4(t0)
    lb   t4, 4(t0)
    sh   t2, 6(t0)
    lhu  t5, 6(t0)
    lh   t6, 6(t0)
    xor  s0, s0, t4
    addi t1, t1, -1
    bne  t1, zero, loop
    lui  s1, 0x8
    addi s1, s1, 1
    sh   s1, 8(t0)
    lh   s2, 8(t0)
    lhu  s3, 8(t0)
    sw   s0, 12(t0)
    sw   s2, 16(t0)
    sw   s3, 20(t0)
    fence rw, rw
    ecall
.section .data
.balign 4
buffer:
    .space 24, 0
