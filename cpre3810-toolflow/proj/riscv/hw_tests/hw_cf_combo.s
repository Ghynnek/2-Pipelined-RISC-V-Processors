# hw_cf_combo.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Combinations of control-flow instructions in the pipeline at once.
# Cases: K1 taken branch with a jal in its shadow (jal squashed)
#        K2 jal with a taken branch in its shadow (branch squashed)
#        K3 not-taken branch immediately followed by jal
#        K4 taken branch landing directly on another taken branch
#        K5 jalr return landing on a branch
#        K6 wfi in the shadow of a taken branch must NOT halt the CPU
#        K7 load-use stall on a branch operand, then that branch is taken
#        K8 nested loops (inner bne + outer blt) with a function call inside
#        K9 branch in the shadow of jalr (squashed)

.data
val: .word 1

.text
.globl main
main:
    addi  s0, x0, 0          # pass counter
    lui   sp, 0x7FFFF
    addi  sp, sp, -4
    lui   s1, 0x10010
    addi  t0, x0, 1
    addi  t1, x0, 2
    # ---- K1 ----
    bne   t0, t1, k1_ok      # taken
    jal   x0, Fail           # shadow: squashed
    addi  s11, x0, -1
k1_ok:
    addi  s0, s0, 1
    # ---- K2 ----
    jal   x0, k2_ok
    beq   x0, x0, Fail       # shadow: squashed
k2_ok:
    addi  s0, s0, 1
    # ---- K3 ----
    beq   t0, t1, Fail       # not taken
    jal   x0, k3_ok          # immediately after
    addi  s11, x0, -1
k3_ok:
    addi  s0, s0, 1
    # ---- K4: branch -> branch -> branch ----
    blt   t0, t1, k4_a       # taken
    addi  s11, x0, -1
k4_a:
    bge   t1, t0, k4_b       # taken, first instruction at the target
    addi  s11, x0, -1
k4_b:
    bltu  t0, t1, k4_c       # taken
    addi  s11, x0, -1
k4_c:
    addi  s0, s0, 1
    # ---- K5: return lands on a branch ----
    jal   ra, ret_now
    beq   t0, t0, k5_ok      # first instruction after the return: taken
    addi  s11, x0, -1
k5_ok:
    addi  s0, s0, 1
    # ---- K6: wfi in the shadow ----
    bgeu  t1, t0, k6_ok      # taken
    wfi                      # squashed - must not stop the simulation
    wfi
k6_ok:
    addi  s0, s0, 1
    # ---- K7: load-use into a taken branch ----
    lw    t2, 0(s1)          # t2 = 1
    beq   t2, t0, k7_ok      # stall, then taken
    addi  s11, x0, -1
k7_ok:
    addi  s0, s0, 1
    # ---- K8: nested loops with a call ----
    addi  s2, x0, 0          # i
    addi  s3, x0, 0          # total
outer:
    addi  s4, x0, 3          # j = 3
inner:
    addi  a0, s4, 0
    jal   ra, add_to_total   # s3 += j
    addi  s4, s4, -1
    bne   s4, x0, inner      # inner loop, taken twice per outer iteration
    addi  s2, s2, 1
    addi  t3, x0, 3
    blt   s2, t3, outer      # outer loop, taken twice
    addi  s0, s0, 1          # s3 = 3*(3+2+1) = 18
    # ---- K9: branch in the shadow of jalr ----
    la    t4, k9_ok
    jalr  x0, 0(t4)
    beq   x0, x0, Fail       # squashed
k9_ok:
    addi  s0, s0, 1          # s0 = 9
    sw    s0, 0(s1)
    jal   x0, End

ret_now:
    jalr  x0, 0(ra)

add_to_total:
    add   s3, s3, a0
    jalr  x0, 0(ra)

Fail:
    addi  s11, x0, -1
End:
    wfi
