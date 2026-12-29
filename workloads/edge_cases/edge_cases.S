.option norvc
.option norelax
.section .text.start
.globl _start
_start:
    la   s0, data_area
    addi s10, zero, 0          # fail bitmask (0 = all edge cases passed)

    # 1. x0 hardwiring: ALU, load, and JAL targeting zero must keep x0 == 0.
    addi t0, zero, 123
    addi zero, t0, 456
    lw   zero, 0(s0)           # 0xCAFEBABE loaded into x0
    jal  zero, x0_after_jal
x0_after_jal:
    bne  zero, zero, fail_1
    add  t1, zero, zero
    bne  t1, zero, fail_1
    jal  zero, test_2
fail_1:
    ori  s10, s10, 1

    # 2. EX/MEM load blocking stale MEM/WB forwarding:
    #    Older writer writes 0x111 to s1, immediately followed by LW s1 (loads 0xCAFEBABE),
    #    immediately followed by consumer reading s1. Consumer MUST see 0xCAFEBABE, not 0x111.
test_2:
    addi s1, zero, 0x111
    lw   s1, 0(s0)
    add  s2, s1, zero
    lw   t2, 0(s0)             # reference copy (separated from compare)
    nop
    bne  s2, t2, fail_2
    jal  zero, test_3
fail_2:
    ori  s10, s10, 2

    # 3a. Load-use stall directly into conditional branch (taken & not-taken).
test_3:
    lw   t3, 4(s0)             # loads 0x00000042
    beq  t3, zero, fail_3
    lw   t4, 8(s0)             # loads 0x00000042
    bne  t3, t4, fail_3
    jal  zero, test_3b
fail_3:
    ori  s10, s10, 4

    # 3b. Load-use stall directly into JALR + 4. JALR bit-0 clearing.
test_3b:
    la   t5, jalr_target
    ori  t5, t5, 1             # set bit 0 -> must clear to even aligned address
    sw   t5, 12(s0)
    lw   t6, 12(s0)            # load target|1
    jalr ra, 0(t6)             # immediate load-use into JALR with bit 0 set
    ori  s10, s10, 8           # should NOT execute
    jal  zero, test_3c
jalr_target:
    # Confirm return link in ra is aligned and points to instruction after jalr
    andi t0, ra, 3
    bne  t0, zero, fail_3b
    jal  zero, test_3c
fail_3b:
    ori  s10, s10, 16

    # 3c. Load-use stall directly into store address.
test_3c:
    la   t0, scratch
    sw   t0, 16(s0)
    addi t1, zero, 0x555
    lw   t2, 16(s0)            # load address of scratch
    sw   t1, 0(t2)             # immediate load-use as store base address
    lw   t3, 0(t0)
    bne  t3, t1, fail_3c
    jal  zero, test_3d
fail_3c:
    ori  s10, s10, 32

    # 3d. Load-use stall directly into store data.
test_3d:
    lw   t4, 0(s0)             # loads 0xCAFEBABE
    sw   t4, 4(t0)             # immediate load-use as store data
    lw   t5, 4(t0)
    lw   t6, 0(s0)
    nop
    bne  t5, t6, fail_3d
    jal  zero, done
fail_3d:
    ori  s10, s10, 64

done:
    # 5. ECALL drain-before-halted: store signature immediately before ECALL.
    la   a0, signature
    sw   s2, 4(a0)             # expected: 0xCAFEBABE (from test 2)
    sw   s10, 0(a0)            # expected: 0 (no failures) — directly before ecall!
    ecall

.section .data
.balign 4
data_area:
    .word 0xCAFEBABE           # +0
    .word 0x00000042           # +4
    .word 0x00000042           # +8
    .word 0x00000000           # +12 (jalr target | 1)
    .word 0x00000000           # +16 (pointer to scratch)
scratch:
    .word 0x00000000           # +0
    .word 0x00000000           # +4
signature:
    .word 0xFFFFFFFF           # +0: fail bitmask (0 on PASS)
    .word 0x00000000           # +4: loaded value check (0xCAFEBABE on PASS)
