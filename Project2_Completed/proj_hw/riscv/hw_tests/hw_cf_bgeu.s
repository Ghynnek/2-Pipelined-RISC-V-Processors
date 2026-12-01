# hw_cf_bgeu.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Control hazard test for bgeu (branch if >= (unsigned)).
# Branches resolve in EX: a taken branch flushes IF/ID and ID/EX (2 bubbles).
# Each taken branch is followed by wrong-path instructions that would write
# s11 = 0xFFFFFFFF, store to memory, or halt (wfi) if they were not squashed;
# RARS never executes them, so the toolflow compare catches any leak.
# Operands are produced by the instructions right before the branch, so the
# branch also exercises EX/MEM and MEM/WB forwarding of its compare inputs.
# Cases: forward taken / not taken with edge-case operands, backward taken,
#        back-to-back branches, branch in the shadow of a taken branch.

.data
flag: .word 0
.text
.globl main
main:
    addi  s0, x0, 0          # pass counter
    lui   s1, 0x10010        # s1 = &flag
    # ---- case 1: 0xFFFFFFFF >= 1 -> TAKEN ----
    addi  t0, x0, -1
    addi  t1, x0, 1
    bgeu  t0, t1, ok1       # taken
    addi  s11, x0, -1        # wrong path 1 (squashed in ID)
    sw    s11, 0(s1)         # wrong path 2 (squashed in IF)
    addi  s11, x0, -2        # wrong path 3 (never fetched)
ok1:
    addi  s0, s0, 1
    # ---- case 2: equal -> TAKEN ----
    addi  t0, x0, 9
    addi  t1, x0, 9
    bgeu  t0, t1, ok2       # taken
    addi  s11, x0, -1        # wrong path 1 (squashed in ID)
    sw    s11, 0(s1)         # wrong path 2 (squashed in IF)
    addi  s11, x0, -2        # wrong path 3 (never fetched)
ok2:
    addi  s0, s0, 1
    # ---- case 3: 1 >= 0xFFFFFFFF false -> NOT taken ----
    addi  t0, x0, 1
    addi  t1, x0, -1
    bgeu  t0, t1, Fail      # not taken: falls through
    addi  s0, s0, 1          # executes (no flush)
    # ---- backward taken branch, then same branch not taken ----
    addi  t2, x0, 0
    addi  t0, x0, 2
    addi  t1, x0, 2
    jal   x0, bk_start
bk_target:
    addi  t2, t2, 1          # executed exactly once
    addi  t0, x0, 1
    addi  t1, x0, 2
bk_start:
    bgeu  t0, t1, bk_target # 1st: taken backward, 2nd: not taken
    addi  s0, s0, 1
    # ---- back-to-back: not-taken branch immediately followed by taken ----
    addi  t3, x0, 1
    addi  t4, x0, -1
    addi  t5, x0, -1
    addi  t6, x0, 1
    bgeu  t3, t4, Fail      # not taken
    bgeu  t5, t6, b2b_ok    # taken
    addi  s11, x0, -1        # wrong path
b2b_ok:
    addi  s0, s0, 1
    # ---- taken branch whose shadow holds another taken branch ----
    bgeu  t5, t6, sh_ok     # taken
    bgeu  t5, t6, Fail      # in the shadow: must be squashed
    addi  s11, x0, -1
sh_ok:
    addi  s0, s0, 1
    sw    s0, 0(s1)          # flag = pass count
    jal   x0, End
Fail:
    addi  s11, x0, -1
End:
    wfi                      # halt is always the last instruction
