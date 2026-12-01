# hw_fwd_exmem.s
# Team E_08 - Project 2 hardware-scheduled pipeline test
# Cases: D1 EX/MEM -> EX forward on rs1
#        D2 EX/MEM -> EX forward on rs2
#        D17 both operands forwarded from EX/MEM (same register)
# Every instruction consumes the result of the instruction immediately
# before it (distance 1), so each one needs the EX/MEM -> EX path.
# Expected values are in the comments; RARS produces the reference trace.

.text
.globl main
main:
    addi  t0, x0, 5          # t0 = 5
    addi  t1, t0, 3          # D1 rs1 <- EX/MEM : t1 = 8
    add   t2, x0, t1         # D2 rs2 <- EX/MEM : t2 = 8
    sub   t3, t2, x0         # D1 (R-type rs1)  : t3 = 8
    add   t4, t3, t3         # D17 rs1&rs2 <- EX/MEM : t4 = 16
    add   t4, t4, t4         # D17 again             : t4 = 32
    slli  t5, t4, 2          # D1 shift-imm          : t5 = 128
    sub   t6, x0, t5         # D2                    : t6 = -128
    srai  s0, t6, 3          # D1                    : s0 = -16
    xor   s1, s0, t6         # D1 (rs2 from MEM/WB)  : s1 = 0x70
    or    s2, t0, s1         # D2                    : s2 = 0x75
    and   s3, s2, s2         # D17                   : s3 = 0x75
    slt   s4, s0, s3         # D1 signed compare     : s4 = 1
    sltu  s5, s3, s4         # D2                    : s5 = 0
    andi  s6, s3, 0x0F       # D1 (s3 now in MEM/WB) : s6 = 5
    ori   s7, s6, 0x100      # D1                    : s7 = 0x105
    xori  s8, s7, -1         # D1                    : s8 = 0xFFFFFEFA
    sltiu s9, s8, 1          # D1                    : s9 = 0
    slti  s10, s8, 0         # D1 (s8 now MEM/WB)    : s10 = 1
    sll   s11, s10, s10      # D17                   : s11 = 2
    srl   a0, s8, s11        # D2                    : a0 = 0x3FFFFFBE
    sra   a1, s8, s11        # D1/D2 mix             : a1 = 0xFFFFFFBE
    # running chain of 8 dependent adds (EX/MEM every cycle)
    addi  a2, x0, 1
    add   a2, a2, a2         # 2
    add   a2, a2, a2         # 4
    add   a2, a2, a2         # 8
    add   a2, a2, a2         # 16
    add   a2, a2, a2         # 32
    add   a2, a2, a2         # 64
    add   a2, a2, a2         # 128
    wfi
