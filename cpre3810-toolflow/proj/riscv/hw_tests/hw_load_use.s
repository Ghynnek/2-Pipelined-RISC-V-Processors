# hw_load_use.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Cases: D6  load-use stall, consumer reads loaded reg on rs1
#        D7  load-use stall, consumer reads loaded reg on rs2
#        D8  load, 1 independent instr, use  -> NO stall, MEM/WB forward
#        D12 load -> load base address (pointer chasing) -> stall
#        D21 every load width (lb, lbu, lh, lhu, lw) forwarded after stall
#            (checks the forwarded value is the sign/zero-extended WB value)
#        D22 back-to-back load-use stalls

.data
vals:  .word 0x00000011, 0x00000022, 0xFFFF8081, 0
ptr0:  .word ptr1
ptr1:  .word ptr2
ptr2:  .word 0x00000ABC

.text
.globl main
main:
    lui   s0, 0x10010        # s0 = &vals (0x10010000)
    # ---- D6: rs1 ----
    lw    t0, 0(s0)          # t0 = 0x11
    addi  t1, t0, 1          # D6 stall 1, then MEM/WB fwd : t1 = 0x12
    # ---- D7: rs2 ----
    lw    t2, 4(s0)          # t2 = 0x22
    sub   t3, x0, t2         # D7 : t3 = -0x22
    # ---- D8: one instruction between -> no stall ----
    lw    t4, 0(s0)          # t4 = 0x11
    addi  a7, x0, 1          # independent
    add   t5, t4, t4         # D8 MEM/WB fwd, no bubble : t5 = 0x22
    # ---- two instructions between -> WB bypass, no stall ----
    lw    t6, 4(s0)
    addi  a7, x0, 2
    addi  a6, x0, 3
    add   s1, t6, x0         # s1 = 0x22
    # ---- D21: every load width followed immediately by a use ----
    lb    a0, 8(s0)          # 0x81 -> 0xFFFFFF81
    addi  a0, a0, 0          # D21 lb  : 0xFFFFFF81
    lbu   a1, 8(s0)
    addi  a1, a1, 0          # D21 lbu : 0x00000081
    lh    a2, 8(s0)          # 0x8081 -> 0xFFFF8081
    addi  a2, a2, 0          # D21 lh
    lhu   a3, 8(s0)
    addi  a3, a3, 0          # D21 lhu : 0x00008081
    lb    a4, 11(s0)         # 0xFF -> -1
    add   a5, a4, a4         # D21 : a5 = -2
    # ---- D22: back-to-back load-use pairs ----
    lw    s2, 0(s0)
    add   s3, s2, s2         # stall : 0x22
    lw    s4, 4(s0)
    add   s5, s3, s4         # stall, rs1 EX/MEM? no: s3 in MEM/WB after bubble; s5 = 0x44
    # ---- D12: pointer chasing (load feeds next load's address) ----
    lui   s6, 0x10010
    addi  s6, s6, 16         # s6 = &ptr0  (ALU -> load base, EX/MEM fwd)
    lw    s7, 0(s6)          # s7 = &ptr1 (address dependent on previous ALU op)
    lw    s8, 0(s7)          # D12 stall : s8 = &ptr2
    lw    s9, 0(s8)          # D12 stall : s9 = 0xABC
    addi  s10, s9, 1         # D6 stall  : s10 = 0xABD
    # ---- load into x0 must NOT stall a consumer of x0 ----
    lw    x0, 0(s0)
    add   s11, x0, x0        # s11 = 0, no stall needed
    wfi
