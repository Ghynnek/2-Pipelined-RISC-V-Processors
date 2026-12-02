# hw_data_combo.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Combinations of data-hazard cases that are active in the SAME cycle.
# Cases: C1 load-use stall while another operand needs EX/MEM fwd after it
#        C2 load-use stall while WB -> ID bypass is also active
#        C3 stall immediately followed by a second stall (chain of loads)
#        C4 forwarding both operands from different stages into a store
#        C5 load-use stall into a taken branch (stall then flush)
#        C6 a small loop: array sum where every iteration hits load-use,
#           EX/MEM and MEM/WB forwarding and a taken backward branch

.data
arr:  .word 3, 1, 4, 1, 5, 9, 2, 6
out:  .word 0, 0, 0, 0

.text
.globl main
main:
    lui   s0, 0x10010        # s0 = &arr
    # ---- C1 ----
    addi  t0, x0, 10
    lw    t1, 0(s0)          # t1 = 3
    add   t2, t1, t0         # stall on t1 (rs1); t0 then comes from regfile/bypass : 13
    add   t3, t2, t1         # rs1 EX/MEM, rs2 MEM/WB : 16
    # ---- C2 ----
    addi  t4, x0, 7          # in WB during the stall cycle of 'add t6'
    addi  a7, x0, 0          # filler (in MEM during the stall)
    lw    t5, 4(s0)          # t5 = 1 (in EX during the stall)
    add   t6, t5, t4         # load-use stall on t5 WHILE WB->ID bypass of t4
                             # is active; t4 then read from the regfile : 8
    # ---- C3: lw -> lw -> use ----
    lw    a0, 8(s0)          # 4
    lw    a1, 12(s0)         # 1  (no dependence)
    add   a2, a1, a0         # stall on a1, a0 from MEM/WB : 5
    # ---- C4: store, rs1 from MEM/WB, rs2 from EX/MEM ----
    addi  a3, s0, 32         # &out  (MEM/WB when sw is in EX)
    add   a4, a2, t3         # 21    (EX/MEM when sw is in EX)
    sw    a4, 0(a3)          # out[0] = 21
    # ---- C5: load-use into a taken branch ----
    lw    a5, 16(s0)         # 5
    bge   a5, a2, c5_ok      # stall then taken (5 >= 5)
    addi  s11, x0, -1        # wrong path
c5_ok:
    # ---- C6: array sum loop ----
    addi  s1, x0, 0          # sum
    addi  s2, x0, 8          # count
    add   s3, s0, x0         # pointer
loop:
    lw    s4, 0(s3)          # load element
    add   s1, s1, s4         # load-use stall + EX/MEM-forwarded sum chain
    addi  s3, s3, 4          # pointer++
    addi  s2, s2, -1         # count--
    bne   s2, x0, loop       # EX/MEM fwd into branch, taken 7 times
    sw    s1, 4(a3)          # out[1] = 31
    lw    s5, 4(a3)          # s5 = 31
    sw    s5, 8(a3)          # load -> store data stall : out[2] = 31
    wfi
