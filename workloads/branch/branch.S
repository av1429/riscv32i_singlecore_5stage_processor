.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    addi t0, zero, 256
    addi t1, zero, 0
    addi t2, zero, 0
loop:
    andi t3, t1, 1
    beq  t3, zero, even
    addi t2, t2, 3
    jal  zero, join
even:
    addi t2, t2, 1
join:
    blt  t2, zero, unexpected
    bgeu t1, t0, finish
    addi t1, t1, 1
    bltu t1, t0, loop
finish:
    la   t4, signature
    sw   t2, 0(t4)
    ecall
unexpected:
    ebreak
.section .data
.balign 4
signature:
    .word 0
