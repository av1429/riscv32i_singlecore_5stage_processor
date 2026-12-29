.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, dmem_base
    addi t0, zero, 0x321
    sw   t0, 0(s0)             # must commit before trap
    .word 0x02000033           # M-extension MUL encoding -> illegal in RV32I -> trapCause = 2
    sw   zero, 0(s0)           # must NOT execute
    ecall
.section .data
.balign 4
dmem_base:
    .word 0
