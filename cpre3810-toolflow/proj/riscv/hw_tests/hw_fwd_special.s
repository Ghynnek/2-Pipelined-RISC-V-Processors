# hw_fwd_special.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Producers whose result is NOT the ALU output, and register-x0 corner cases.
# Cases: D13a lui   -> consumer (EX/MEM fwd must pick the immediate)
#        D13b auipc -> consumer (ALU result = PC + imm)
#        D13c jal   -> consumer of the link register (must pick PC+4)
#        D13d jalr  -> consumer of the link register
#        D14  writes to x0 are never forwarded / bypassed
#        D16  same register written twice in flight: newest value wins
#             (EX/MEM has priority over MEM/WB)

.text
.globl main
main:
    # ---- D13a: lui -> EX/MEM and MEM/WB ----
    lui   t0, 0xABCDE        # t0 = 0xABCDE000
    addi  t1, t0, 0x123      # EX/MEM fwd of lui : t1 = 0xABCDE123
    lui   t2, 0x00001        # t2 = 0x1000
    addi  a7, x0, 1
    add   t3, t2, t2         # MEM/WB fwd of lui : t3 = 0x2000
    # ---- D13b: auipc ----
    auipc t4, 0              # t4 = PC
    sub   t5, t4, t4         # EX/MEM fwd : t5 = 0
    auipc t6, 0
    addi  t6, t6, 0          # t6 = PC of auipc
    # ---- D13c: jal link register used right after the jump ----
    jal   ra, after_jal      # ra = PC+4
    addi  s11, x0, -1        # wrong path (must be flushed)
after_jal:
    addi  s0, ra, 0          # s0 = return address (link value fwd)
    # ---- D13d: jalr writes link, target uses forwarded base ----
    auipc s1, 0
    addi  s1, s1, 20         # s1 = address of 'jr_target' (EX/MEM fwd -> jalr base)
    jalr  s2, 0(s1)          # s2 = PC+4, jump to jr_target
    addi  s11, x0, -1        # wrong path
    addi  s11, x0, -1        # wrong path
jr_target:
    sub   s3, s2, s1         # s3 = (PC_jalr+4) - jr_target = -8  (link fwd)
    # ---- D14: x0 ----
    addi  x0, x0, 55         # write to x0 is discarded
    add   s4, x0, x0         # must read 0, NOT 55 : s4 = 0
    addi  x0, x0, 66
    addi  a7, x0, 2
    addi  s5, x0, 1          # MEM/WB has rd=x0 -> no fwd : s5 = 1
    lui   x0, 0xFFFFF
    addi  a6, x0, 3
    addi  a5, x0, 4
    add   s6, x0, x0         # WB has rd=x0 -> no bypass : s6 = 0
    # ---- D16: double write, newest wins ----
    addi  s7, x0, 1          # older (will be in MEM/WB)
    addi  s7, x0, 2          # newer (in EX/MEM)
    add   s8, s7, x0         # must get 2 : s8 = 2
    addi  s9, x0, 10
    addi  s9, s9, 10         # newer write uses older (EX/MEM fwd)
    addi  s9, s9, 10
    add   s10, s9, s9        # s10 = 60
    wfi
