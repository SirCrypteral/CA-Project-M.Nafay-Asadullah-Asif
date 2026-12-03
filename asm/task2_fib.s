# ============================================================================
# Task 2a - Recursive Fibonacci with a real stack, LED/switch I/O and the three new instructions
#
#   main loop:  n = switches            (lw  from 0x300)
#               clamp n to MAXN=24      (bge)       -> fib(24) = 46368 still fits 16 LEDs
#               LEDs = n   for ~1 s     (sw  to 0x200, assembly delay loop)
#               a0 = fib(n)             (recursive procedure: stack frames, jal / jalr)
#               LEDs = fib(n) for ~2 s
#               repeat
#
# New instructions used:   lui  - builds the high part of the delay count (delay)
#                          ori  - builds the low part of the delay count  (delay)
#                          blt  - base case n < 2 of the recursion        (fib)
#   (bge is a free bonus of the same branch logic; bne/jal/jalr are the base-ISA call/loop support)
#
# Stack convention: sp starts at 0x200 (top of the 512-byte data memory) and grows downwards.
# Each fib frame is 12 bytes: ra, s0 (= n), s1 (= fib(n-1)) are saved and restored (callee-saved).
# Delay: 2 cycles per pass (addi + bne); DLY = (DLY_HI<<12) | DLY_LO = 0x7A120 = 500,000 passes
#        = 1,000,000 cycles = 1.000 s at the 1 MHz processor clock.  The simulation image uses 3.
# ============================================================================
        .equ STACK_TOP, 512
        .equ LED_PORT,  512
        .equ SW_PORT,   768
        .equ MAXN,      24
        .equ DLY_HI,    0x7A       # simulation image uses 0
        .equ DLY_LO,    0x120      # simulation image uses 3

main:
        addi sp, zero, STACK_TOP
        addi s2, zero, LED_PORT
        addi s3, zero, SW_PORT
        addi s4, zero, MAXN
loop:
        lw   a0, 0(s3)             # a0 = n (switch value)
        bge  s4, a0, n_ok          # MAXN >= n ?  (bge)
        mv   a0, s4                # no -> clamp n to MAXN
n_ok:
        sw   a0, 0(s2)             # show n on the LEDs
        jal  ra, delay             # ~1 s
        jal  ra, fib               # a0 = fib(a0)
        sw   a0, 0(s2)             # show the result
        jal  ra, delay             # ~2 s
        jal  ra, delay
        j    loop

# ---------------------------------------------------------------------------
# delay: busy-wait ~1 s.  Leaf procedure, only t0 is used (caller-saved).
# ---------------------------------------------------------------------------
delay:
        lui  t0, DLY_HI            # t0 = DLY_HI << 12          (lui)
        ori  t0, t0, DLY_LO        # t0 |= DLY_LO               (ori)
dl_loop:
        addi t0, t0, -1
        bne  t0, zero, dl_loop
        ret

# ---------------------------------------------------------------------------
# int fib(int n):  n in a0, result in a0.  fib(n) = n for n < 2, else fib(n-1) + fib(n-2)
# ---------------------------------------------------------------------------
fib:
        addi sp, sp, -12           # push frame
        sw   ra, 8(sp)
        sw   s0, 4(sp)
        sw   s1, 0(sp)
        addi t0, zero, 2
        blt  a0, t0, fib_ret       # n < 2 -> return n     (blt)
        mv   s0, a0                # s0 = n
        addi a0, s0, -1
        jal  ra, fib               # fib(n-1)
        mv   s1, a0                # s1 = fib(n-1)
        addi a0, s0, -2
        jal  ra, fib               # fib(n-2)
        add  a0, a0, s1            # a0 = fib(n-2) + fib(n-1)
fib_ret:
        lw   s1, 0(sp)             # restore callee-saved registers and ra
        lw   s0, 4(sp)
        lw   ra, 8(sp)
        addi sp, sp, 12            # pop frame
        ret
