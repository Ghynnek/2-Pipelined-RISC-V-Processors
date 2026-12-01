# hw_fwd_store.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Stores are the tricky consumer: rs1 is used in EX (address) but rs2 (the
# data) is only needed in MEM, and it travels through EX/MEM.
# Cases: D9  ALU result -> store DATA (rs2), distance 1 (EX/MEM fwd) and 2
#        D10 ALU result -> store ADDRESS (rs1), distance 1 and 2
#        D11 load -> store data (stall + MEM/WB fwd)
#        D23 load -> store address (stall)
#        D24 store then load same address (memory RAW, no hazard in pipe)
#        D25 sb / sh with forwarded data (lane alignment after forwarding)

.data
buf:   .word 0, 0, 0, 0, 0, 0, 0, 0
src:   .word 0x0BADF00D
pbuf:  .word buf

.text
.globl main
main:
    lui   s0, 0x10010        # s0 = &buf
    # ---- D9: data from EX/MEM ----
    addi  t0, x0, 0x111
    sw    t0, 0(s0)          # D9 rs2 <- EX/MEM : mem[buf] = 0x111
    # ---- D9: data from MEM/WB ----
    addi  t1, x0, 0x222
    addi  a7, x0, 1
    sw    t1, 4(s0)          # D9 rs2 <- MEM/WB : mem[buf+4] = 0x222
    # ---- D10: address from EX/MEM ----
    addi  s1, s0, 8
    sw    t0, 0(s1)          # D10 rs1 <- EX/MEM : mem[buf+8] = 0x111
    # ---- D10 + D9 together: address MEM/WB, data EX/MEM ----
    addi  s2, s0, 12
    addi  t2, x0, 0x333
    sw    t2, 0(s2)          # rs1 MEM/WB, rs2 EX/MEM : mem[buf+12] = 0x333
    # ---- D11: load -> store data ----
    lw    t3, 32(s0)         # t3 = 0x0BADF00D (src)
    sw    t3, 16(s0)         # D11 stall : mem[buf+16] = 0x0BADF00D
    # ---- D23: load -> store address ----
    lw    s3, 36(s0)         # s3 = &buf (pbuf)
    sw    t1, 20(s3)         # D23 stall : mem[buf+20] = 0x222
    # ---- D24: store then dependent load ----
    addi  t4, x0, -7
    sw    t4, 24(s0)
    lw    t5, 24(s0)         # t5 = -7
    add   t6, t5, t5         # stall : t6 = -14
    # ---- D25: sb / sh with forwarded data ----
    addi  a0, x0, 0xAB
    sb    a0, 28(s0)         # EX/MEM data, byte lane 0
    addi  a1, x0, 0xCD
    sb    a1, 29(s0)         # EX/MEM data, byte lane 1
    lui   a2, 0x12345
    addi  a2, a2, 0x678
    sh    a2, 30(s0)         # EX/MEM data, upper half = 0x5678
    lw    a3, 28(s0)         # a3 = 0x5678CDAB
    sh    a3, 0(s0)          # D11 stall, lower half of word 0
    lw    a4, 0(s0)          # a4 = 0x0000CDAB
    wfi
