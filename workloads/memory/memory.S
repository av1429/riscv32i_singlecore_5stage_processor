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

    # Exercise all four byte lanes (offsets 4, 5, 6, 7) with signed/unsigned loads.
    # Lane 0: 0x7F (positive), Lane 1: 0x80 (negative),
    # Lane 2: 0xA5 (negative), Lane 3: 0x5A (positive).
    addi a0, zero, 0x7F
    addi a1, zero, 0x80
    addi a2, zero, 0xA5
    addi a3, zero, 0x5A
    sb   a0, 4(t0)
    sb   a1, 5(t0)
    sb   a2, 6(t0)
    sb   a3, 7(t0)
    lw   a4, 4(t0)          # Expected combined word: 0x5AA5807F
    lb   a5, 5(t0)          # Expected: 0xFFFFFF80 (sign-extended lane 1)
    lbu  a6, 5(t0)          # Expected: 0x00000080 (zero-extended lane 1)
    lb   a7, 6(t0)          # Expected: 0xFFFFFFA5 (sign-extended lane 2)
    lbu  t3, 6(t0)          # Expected: 0x000000A5 (zero-extended lane 2)
    lb   t4, 7(t0)          # Expected: 0x0000005A (sign-extended lane 3)
    lbu  t5, 7(t0)          # Expected: 0x0000005A (zero-extended lane 3)

    # Halfword offset 0 (bytes 8..9) and offset 2 (bytes 10..11) sign vs zero ext.
    lui  s1, 0x8
    addi s1, s1, 1          # 0x00008001 (bit 15 = 1)
    sh   s1, 8(t0)          # Offset 0 of word at +8
    lh   s2, 8(t0)          # Expected: 0xFFFF8001
    lhu  s3, 8(t0)          # Expected: 0x00008001
    lui  s4, 0x7
    addi s4, s4, 0x7FE      # 0x000077FE (bit 15 = 0)
    sh   s4, 10(t0)         # Offset 2 of word at +8
    lh   s5, 10(t0)         # Expected: 0x000077FE
    lhu  s6, 10(t0)         # Expected: 0x000077FE
    # Also test negative halfword at offset 2 (bytes 14..15)
    sh   s1, 14(t0)
    lh   s7, 14(t0)         # Expected: 0xFFFF8001
    lhu  t6, 14(t0)         # Expected: 0x00008001

    # Store final signature words at buffer + 16..64 (13 words starting at signature).
    sw   s0, 16(t0)
    sw   s2, 20(t0)
    sw   s3, 24(t0)
    sw   a4, 28(t0)
    sw   a5, 32(t0)
    sw   a6, 36(t0)
    sw   a7, 40(t0)
    sw   t3, 44(t0)
    sw   t4, 48(t0)
    sw   t5, 52(t0)
    sw   s5, 56(t0)
    sw   s7, 60(t0)
    sw   t6, 64(t0)
    fence rw, rw
    ecall
.section .data
.balign 4
buffer:
    .space 68, 0
