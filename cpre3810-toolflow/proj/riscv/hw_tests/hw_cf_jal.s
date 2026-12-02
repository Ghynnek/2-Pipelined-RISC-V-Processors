# hw_cf_jal.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Control hazard test for jal. jal resolves in EX -> IF/ID and ID/EX flushed.
# Cases: forward jal with rd=x0, forward jal with link (ra) used right away,
#        backward jal, jal -> jal chain, jal whose shadow contains a jalr and
#        a wfi (both must be squashed), function call/return.
# Wrong-path instructions write s11 = 0xFFFFFFFF (never done by RARS).

.text
.globl main
main:
    addi  s0, x0, 0          # pass counter
    lui   sp, 0x7FFFF
    addi  sp, sp, -4         # sp = 0x7FFFEFFC (RARS value)
    # ---- forward jal, rd = x0 ----
    jal   x0, fj1
    addi  s11, x0, -1        # squashed
    addi  s11, x0, -1        # squashed
fj1:
    addi  s0, s0, 1
    # ---- forward jal with link, link consumed immediately (EX/MEM fwd) ----
    jal   ra, fj2
    addi  s11, x0, -1
fj2:
    addi  s1, ra, 0          # s1 = address of the jal + 4
    addi  s0, s0, 1
    # ---- backward jal (loop executed twice via a counter) ----
    addi  t0, x0, 0
    jal   x0, bj_check
bj_body:
    addi  t0, t0, 1
bj_check:
    addi  t1, x0, 2
    blt   t0, t1, bj_body2
    jal   x0, bj_done
bj_body2:
    jal   x0, bj_body        # backward jal
    addi  s11, x0, -1
bj_done:
    addi  s0, s0, 1          # t0 = 2
    # ---- jal -> jal -> jal chain (each target is another jal) ----
    jal   x0, c1
    addi  s11, x0, -1
c1: jal   x0, c2
    addi  s11, x0, -1
c2: jal   x0, c3
    addi  s11, x0, -1
c3: addi  s0, s0, 1
    # ---- shadow of jal holds jalr and wfi: both squashed ----
    auipc t2, 0
    jal   x0, sh_ok
    jalr  x0, 0(t2)          # would loop back if not squashed
    wfi                      # would halt early if not squashed
sh_ok:
    addi  s0, s0, 1
    # ---- function call / return using jal + jalr ----
    addi  a0, x0, 6
    jal   ra, double         # a0 = 12
    addi  a0, a0, 1          # a0 = 13 (return value forwarded)
    jal   ra, double         # a0 = 26
    addi  s0, s0, 1          # s0 = 7
    jal   x0, End

double:
    add   a0, a0, a0
    jalr  x0, 0(ra)
    addi  s11, x0, -1        # squashed
End:
    wfi
