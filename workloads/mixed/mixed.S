.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, values
    la   s1, signature
    addi s2, zero, 8
    addi s3, zero, 0
    auipc s4, 0
    lui  s5, 0x12345
loop:
    lw   a0, 0(s0)
    la   t0, transform
    jalr ra, 0(t0)
    add  s3, s3, a0
    addi s0, s0, 4
    addi s2, s2, -1
    bne  s2, zero, loop
    sw   s3, 0(s1)
    sw   s4, 4(s1)
    sw   s5, 8(s1)
    fence rw, rw
    ecall
transform:
    slli t1, a0, 2
    srli t2, a0, 1
    srai t3, a0, 3
    slti t4, a0, 0
    sltiu t5, a0, 16
    ori  t4, t4, 16
    xori t5, t5, 3
    andi t4, t4, 31
    xor  a0, t1, t2
    add  a0, a0, t3
    or   a0, a0, t4
    sub  a0, a0, t5
    jalr zero, 0(ra)
.section .data
.balign 4
values:
    .word 1, -1, 7, 16, -32, 127, 256, -1024
signature:
    .word 0, 0, 0
