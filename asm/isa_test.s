# ============================================================================
# Self-checking instruction test (run by sim/tb_isa.v).
#   a0 (x10) counts passed checks, a1 (x11) holds a failure code (0 = none).
#   Expected at the end:  a0 = 14, a1 = 0  plus the register values checked in the testbench.
# ============================================================================
        addi x10, x0, 0
        addi x11, x0, 0
# ---- lui / ori --------------------------------------------------------------
        lui  x5, 0x12345           # x5  = 0x12345000
        ori  x6, x5, 0x678         # x6  = 0x12345678
        lui  x7, 0xFFFFF           # x7  = 0xFFFFF000  (-4096)
        ori  x28, x0, -1           # x28 = 0xFFFFFFFF  (ori sign-extends its immediate)
        ori  x29, x7, 0x0FF        # x29 = 0xFFFFF0FF
        ori  x30, x6, 0x0F0        # x30 = 0x123456F8  (bits overlap: OR gives ...6F8, ADD would give ...768)
# ---- blt (signed) -----------------------------------------------------------
        addi x12, x0, -5
        addi x13, x0, 3
        blt  x12, x13, b1          # -5 < 3        taken
        addi x11, x0, 1
        j    done
b1:     addi x10, x10, 1           # pass 1
        blt  x13, x12, bad         # 3 < -5        not taken
        addi x10, x10, 1           # pass 2
        blt  x13, x13, bad         # 3 < 3         not taken
        addi x10, x10, 1           # pass 3
        blt  x7, x13, b2           # -4096 < 3     taken (would be false if unsigned)
        addi x11, x0, 2
        j    done
b2:     addi x10, x10, 1           # pass 4
        addi x14, x0, -2
        blt  x12, x14, b3          # -5 < -2       taken (both negative)
        addi x11, x0, 3
        j    done
b3:     addi x10, x10, 1           # pass 5
# ---- bge --------------------------------------------------------------------
        bge  x13, x12, c1          # 3 >= -5       taken
        addi x11, x0, 4
        j    done
c1:     addi x10, x10, 1           # pass 6
        bge  x12, x13, bad         # -5 >= 3       not taken
        addi x10, x10, 1           # pass 7
        bge  x13, x13, c2          # 3 >= 3        taken
        addi x11, x0, 5
        j    done
c2:     addi x10, x10, 1           # pass 8
# ---- bne --------------------------------------------------------------------
        bne  x12, x13, d1          # taken
        addi x11, x0, 6
        j    done
d1:     addi x10, x10, 1           # pass 9
        bne  x13, x13, bad         # not taken
        addi x10, x10, 1           # pass 10
# ---- jal (link + return via jalr) -------------------------------------------
call_site:
        jal  x1, func              # x1 = address of ret_pt
ret_pt: addi x10, x10, 1           # pass 11 (only reached after func returns)
# ---- jalr: target LSB is cleared ---------------------------------------------
        jal  x18, over             # x18 = address of tgt
tgt:    addi x10, x10, 1           # pass 12 (reached through jalr)
        j    after_jalr
over:   addi x19, x18, 1           # odd address: jalr must clear bit 0
        jalr x20, 0(x19)           # jumps to tgt, x20 = address of the next instruction
after_jalr:
# ---- backward bne loop: sum = 5+4+3+2+1 -------------------------------------
        addi x21, x0, 0
        addi x22, x0, 5
sum_lp: add  x21, x21, x22
        addi x22, x22, -1
        bne  x22, x0, sum_lp
        addi x25, x21, -15
        bne  x25, x0, bad
        addi x10, x10, 1           # pass 13
# ---- stack push / pop with sp -----------------------------------------------
        addi x2, x0, 512
        addi x23, x0, 111
        addi x2, x2, -4
        sw   x23, 0(x2)
        lw   x24, 0(x2)
        addi x2, x2, 4
        addi x25, x24, -111
        bne  x25, x0, bad
        addi x10, x10, 1           # pass 14
        j    done
bad:    addi x11, x0, 99
done:   beq  x0, x0, done
func:   addi x15, x0, 0x55
        jalr x0, 0(x1)
