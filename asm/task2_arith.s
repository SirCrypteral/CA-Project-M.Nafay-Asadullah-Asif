# ============================================================================
# Task 2a/2b - Loop-based arithmetic sequence with a real stack and the three new instructions
#
#   Switch inputs (read with lw from 0x300):
#       sw[3:0]  = a  first term          sw[7:4]  = d  common difference
#       sw[11:8] = n  number of terms (0 is treated as 1, max 15)
#       sw[15]   = START
#   Behaviour:
#       idle   : LEDs = 0, wait until sw[15] = 1                       (inputs latched when a run starts)
#       run    : for i = 0..n-1 show term_i = a + i*d on the LEDs for ~0.5 s   (term += d, no multiply)
#       result : show sum = term_0 + ... + term_(n-1) for ~2 s
#       pattern: show 0xA5A5 for ~1 s, then go back to idle (restarts at once if START is still 1)
#
# New instructions used (all three are visible on the LEDs):
#       blt  - loop condition of run_sequence       -> number of terms shown = n
#       lui  - high part of the delay count (delay) and of the LED pattern 0xA5A5 (main)
#       ori  - low  part of the delay count (delay) and of the LED pattern 0xA5A5 (main); the pattern applies
#              ori twice, so 0xA5A5 on the LEDs proves a real OR (an add would show 0xAB4A)
#   Supporting instructions (base ISA of this processor): bne, jal, jalr (ret), add, and, srl, addi, lw, sw, beq
#
# Procedures and stack (sp starts at 0x200 = top of the 512-byte data memory, grows down):
#       main -> run_sequence(a0=a, a1=d, a2=n) -> a0 = sum     frame 24 B: ra, s0..s4 saved/restored
#            -> show_value(a0=value, a1=half-seconds)          frame  4 B: ra
#            -> delay                                          leaf, only t0 (caller-saved), no frame
#   main keeps sentinel values in s0..s4 and its own constants in s5..s8; they must survive every call.
#
# Delay: delay = 2 cycles per pass (addi + bne); count = (DLY_HI<<12)|DLY_LO = 0x3D090 = 250,000 passes
#        = 500,000 cycles = 0.5 s at the 1 MHz processor clock.  The simulation image uses 0x00003.
# ============================================================================
        .equ STACK_TOP, 512
        .equ LED_PORT,  512
        .equ SW_PORT,   768
        .equ DLY_HI,    0x3D       # simulation image uses 0
        .equ DLY_LO,    0x090      # simulation image uses 3
        .equ PAT_HI,    0xA        # LED pattern 0xA5A5 = (0xA << 12) | 0x5A5
        .equ PAT_LO,    0x5A5

main:
        addi sp, zero, STACK_TOP
        addi s5, zero, LED_PORT        # s5 = LED port address
        addi s6, zero, SW_PORT         # s6 = switch port address
        addi s7, zero, 15              # s7 = 0xF field mask
        lui  s8, 8                     # s8 = 0x8000 START mask
        addi s0, zero, 0x101           # sentinels: must be unchanged after every call
        addi s1, zero, 0x202
        addi s2, zero, 0x303
        addi s3, zero, 0x404
        addi s4, zero, 0x505
idle:
        sw   zero, 0(s5)               # LEDs off
wait_start:
        lw   t1, 0(s6)                 # read switches
        and  t2, t1, s8                # isolate START (sw[15])
        beq  t2, zero, wait_start
        and  a0, t1, s7                # a = sw[3:0]
        addi t3, zero, 4
        srl  a1, t1, t3
        and  a1, a1, s7                # d = sw[7:4]
        addi t3, zero, 8
        srl  a2, t1, t3
        and  a2, a2, s7                # n = sw[11:8]
        bne  a2, zero, n_ok
        addi a2, zero, 1               # n = 0 is treated as 1
n_ok:
        jal  ra, run_sequence          # a0 = sum
        addi a1, zero, 4               # sum for 4 * 0.5 s = 2 s
        jal  ra, show_value
        lui  a0, PAT_HI                # a0 = 0xA000                       (lui)
        ori  a0, a0, PAT_LO            # a0 = 0xA5A5                       (ori)
        ori  a0, a0, PAT_LO            # again: OR is idempotent, still 0xA5A5 (an ADD would give 0xAB4A)  (ori)
        addi a1, zero, 2               # pattern for 2 * 0.5 s = 1 s
        jal  ra, show_value
        j    idle

# ---------------------------------------------------------------------------
# run_sequence(a0 = a, a1 = d, a2 = n) -> a0 = sum.  Shows every term for 0.5 s.
#   s0 = term, s1 = d, s2 = n, s3 = i, s4 = sum   (callee-saved: saved and restored)
# ---------------------------------------------------------------------------
run_sequence:
        addi sp, sp, -24               # push frame
        sw   ra, 20(sp)
        sw   s0, 16(sp)
        sw   s1, 12(sp)
        sw   s2, 8(sp)
        sw   s3, 4(sp)
        sw   s4, 0(sp)
        mv   s0, a0                    # term = a
        mv   s1, a1                    # d
        mv   s2, a2                    # n
        addi s3, zero, 0               # i = 0
        addi s4, zero, 0               # sum = 0
rs_loop:
        mv   a0, s0
        addi a1, zero, 1               # show the term for 1 * 0.5 s
        jal  ra, show_value
        add  s4, s4, s0                # sum += term
        add  s0, s0, s1                # term += d
        addi s3, s3, 1                 # i++
        blt  s3, s2, rs_loop           # while (i < n)                      (blt)
        mv   a0, s4                    # return sum
        lw   s4, 0(sp)                 # restore callee-saved registers and ra
        lw   s3, 4(sp)
        lw   s2, 8(sp)
        lw   s1, 12(sp)
        lw   s0, 16(sp)
        lw   ra, 20(sp)
        addi sp, sp, 24                # pop frame
        ret

# ---------------------------------------------------------------------------
# show_value(a0 = value, a1 = number of 0.5 s units): LEDs = value, then wait.  a0 is preserved.
# ---------------------------------------------------------------------------
show_value:
        addi sp, sp, -4
        sw   ra, 0(sp)
        addi t1, zero, LED_PORT
        sw   a0, 0(t1)                 # memory-mapped LED write
sv_wait:
        jal  ra, delay                 # 0.5 s
        addi a1, a1, -1
        bne  a1, zero, sv_wait
        lw   ra, 0(sp)
        addi sp, sp, 4
        ret

# ---------------------------------------------------------------------------
# delay: busy-wait 0.5 s.  Leaf procedure, only t0 is used (caller-saved).
# ---------------------------------------------------------------------------
delay:
        lui  t0, DLY_HI                # t0 = DLY_HI << 12                  (lui)
        ori  t0, t0, DLY_LO            # t0 |= DLY_LO                       (ori)
dl_loop:
        addi t0, t0, -1
        bne  t0, zero, dl_loop
        ret
