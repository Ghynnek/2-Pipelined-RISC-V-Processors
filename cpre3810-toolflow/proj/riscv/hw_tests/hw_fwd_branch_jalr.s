# hw_fwd_branch_jalr.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Branches and jalr consume registers in EX, so they need forwarding too.
# Cases: D18a ALU -> branch operand, distance 1 (EX/MEM) and 2 (MEM/WB)
#        D18b load -> branch operand (load-use stall, then the branch flush)
#        D19a ALU -> jalr base (EX/MEM fwd)
#        D19b load -> jalr base (stall)
# A wrong decision jumps to Fail, which writes 0xFFFFFFFF to s11 (a write
# RARS never makes), so the toolflow comparison flags it immediately.

.data
target_tbl: .word 0          # filled at run time with a code address
one:        .word 1

.text
.globl main
main:
    addi  s0, x0, 0          # pass counter
    lui   s1, 0x10010        # s1 = &target_tbl
    # ---- D18a: EX/MEM -> branch ----
    addi  t0, x0, 5
    addi  t1, x0, 5
    beq   t0, t1, ok1        # rs2 <- EX/MEM, rs1 <- MEM/WB : taken
    jal   x0, Fail
ok1:
    addi  s0, s0, 1
    addi  t2, x0, 3
    addi  a7, x0, 0
    blt   t2, t0, ok2        # rs1 <- MEM/WB : 3 < 5 taken
    jal   x0, Fail
ok2:
    addi  s0, s0, 1
    addi  t3, x0, -1
    bltu  t3, t0, Fail       # rs1 <- EX/MEM : 0xFFFFFFFF < 5 unsigned? no -> not taken
    addi  s0, s0, 1
    # ---- D18b: load -> branch ----
    lw    t4, 4(s1)          # t4 = 1
    bne   t4, x0, ok3        # stall 1, then MEM/WB fwd : taken
    jal   x0, Fail
ok3:
    addi  s0, s0, 1
    lw    t5, 4(s1)
    beq   t5, x0, Fail       # stall, not taken
    addi  s0, s0, 1
    # ---- D19a: ALU -> jalr base ----
    auipc t6, 0
    addi  t6, t6, 12         # t6 = address of j1 (EX/MEM fwd to jalr)
    jalr  x0, 0(t6)
j1:
    addi  s0, s0, 1          # reached through jalr
    # ---- D19b: load -> jalr base ----
    auipc a0, 0
    addi  a0, a0, 20         # a0 = address of j2
    sw    a0, 0(s1)          # store code address (data fwd EX/MEM)
    lw    a1, 0(s1)          # a1 = j2
    jalr  ra, 0(a1)          # stall, then MEM/WB fwd; ra = PC+4
j2:
    addi  s0, s0, 1
    sub   a2, a1, ra         # a2 = j2 - (jalr+4) = 0 ; ra forwarded
    beq   a2, x0, done       # EX/MEM -> branch
    jal   x0, Fail
done:
    addi  s0, s0, 1          # s0 = 8
    jal   x0, End
Fail:
    addi  s11, x0, -1
End:
    wfi
