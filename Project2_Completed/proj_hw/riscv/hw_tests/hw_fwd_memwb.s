# hw_fwd_memwb.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Cases: D3 MEM/WB -> EX forward on rs1          (producer 2 instrs earlier)
#        D4 MEM/WB -> EX forward on rs2
#        D5 WB -> ID register-file bypass         (producer 3 instrs earlier)
#        D15 rs1 from EX/MEM and rs2 from MEM/WB at the same time
# Independent "filler" instructions put exactly 1 or 2 instructions between
# producer and consumer so the other forwarding paths are NOT used.

.text
.globl main
main:
    # ---- D3: distance 2, rs1 ----
    addi  t0, x0, 7          # producer
    addi  a7, x0, 1          # filler
    addi  t1, t0, 1          # D3 rs1 <- MEM/WB : t1 = 8
    # ---- D4: distance 2, rs2 ----
    addi  t2, x0, 20         # producer
    addi  a7, x0, 2          # filler
    sub   t3, x0, t2         # D4 rs2 <- MEM/WB : t3 = -20
    # ---- D5: distance 3, rs1 and rs2 (register-file bypass in ID) ----
    addi  t4, x0, 100        # producer
    addi  a7, x0, 3          # filler
    addi  a6, x0, 4          # filler
    add   t5, t4, t4         # D5 bypass both : t5 = 200
    addi  t6, x0, 9          # producer
    addi  a7, x0, 5          # filler
    addi  a6, x0, 6          # filler
    sub   s0, t5, t6         # D5 bypass rs2 : s0 = 191
    # ---- distance 4: no hazard at all (control case) ----
    addi  s1, x0, 33
    addi  a7, x0, 7
    addi  a6, x0, 8
    addi  a5, x0, 9
    add   s2, s1, x0         # reads register file normally : s2 = 33
    # ---- D15: rs1 from EX/MEM, rs2 from MEM/WB simultaneously ----
    addi  s3, x0, 1000       # will be in MEM/WB
    addi  s4, x0, 24         # will be in EX/MEM
    sub   s5, s4, s3         # D15 : s5 = 24 - 1000 = -976
    # ---- D15 mirrored: rs1 from MEM/WB, rs2 from EX/MEM ----
    addi  s6, x0, 50
    addi  s7, x0, 8
    sll   s8, s6, s7         # s8 = 50 << 8 = 12800
    # ---- all three paths in flight at once ----
    addi  s9, x0, 3          # -> bypass (WB) for a3
    addi  s10, x0, 4         # -> MEM/WB for a3
    addi  s11, x0, 5         # -> EX/MEM for a3
    add   a0, s10, s11       # rs1 MEM/WB, rs2 EX/MEM : a0 = 9
    add   a1, a0, s9         # rs1 EX/MEM, rs2 bypass/regfile : a1 = 12
    wfi
