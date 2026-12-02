# hw_cf_jalr.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Control hazard test for jalr. jalr resolves in EX (target = rs1 + imm,
# bit 0 cleared) -> IF/ID and ID/EX flushed.
# Cases: jalr rd=x0 with base forwarded from EX/MEM, jalr with non-zero
#        offset, jalr target with bit 0 set (must be cleared), jalr through
#        a jump table loaded from memory (load-use stall + flush), jalr link
#        register (rd = rs1 = ra), nested calls/returns 4 deep (recursion).

.data
jtab: .word 0, 0, 0

.text
.globl main
main:
    addi  s0, x0, 0          # pass counter
    lui   sp, 0x7FFFF
    addi  sp, sp, -4
    # ---- jalr rd=x0, base from EX/MEM ----
    auipc t0, 0
    addi  t0, t0, 16         # t0 -> r1
    jalr  x0, 0(t0)
    addi  s11, x0, -1
r1: addi  s0, s0, 1
    # ---- jalr with offset ----
    auipc t1, 0              # t1 = this PC
    jalr  x0, 12(t1)         # -> t1 + 12 = r2
    addi  s11, x0, -1
r2: addi  s0, s0, 1
    # ---- jalr with odd target: bit 0 cleared ----
    auipc t2, 0
    addi  t2, t2, 17         # odd address -> r3 + 1
    jalr  x0, 0(t2)          # jumps to r3
    addi  s11, x0, -1
r3: addi  s0, s0, 1
    # ---- jump table in memory ----
    lui   s1, 0x10010        # &jtab
    la    t3, case_b
    sw    t3, 4(s1)
    lw    t4, 4(s1)
    jalr  ra, 0(t4)          # load-use stall then jump ; ra = PC+4
    addi  s0, s0, 1          # executed on return
    # ---- jalr link register = base register ----
    la    ra, r5
    jalr  ra, 0(ra)          # target uses OLD ra, writes new ra
    addi  s11, x0, -1
r5: addi  s0, s0, 1
    addi  s2, ra, 0          # s2 = address of the jalr + 4
    # ---- recursion depth 4 (sum 4+3+2+1) ----
    addi  a0, x0, 4
    jal   ra, rsum           # a0 = 10
    addi  s0, s0, 1
    jal   x0, End

case_b:
    addi  s3, x0, 0xB
    jalr  x0, 0(ra)          # return (ra forwarded? produced 2 instrs earlier)
    addi  s11, x0, -1

# rsum(n): returns n + rsum(n-1), rsum(0) = 0
rsum:
    addi  sp, sp, -8
    sw    ra, 4(sp)
    sw    a0, 0(sp)
    beq   a0, x0, rs_base
    addi  a0, a0, -1
    jal   ra, rsum
    lw    t5, 0(sp)
    add   a0, a0, t5         # load-use stall
    jal   x0, rs_ret
rs_base:
    addi  a0, x0, 0
rs_ret:
    lw    ra, 4(sp)
    addi  sp, sp, 8
    jalr  x0, 0(ra)          # ra from MEM/WB (load 2 instrs earlier)
End:
    wfi
