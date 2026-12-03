# ============================================================================
# Task 1 - Lab 10 FSM program on the integrated single-cycle processor (1 MHz clock)
#
#   S0 (input_wait): LEDs = 0, wait until switches != 0
#   S1 (count_loop): show the captured value on the LEDs, wait ~1 s, decrement,
#                    repeat until the count reaches 0, then return to S0.
#   Switches are ignored while counting.  Memory map: LEDs 0x200 (sw), switches 0x300 (lw).
#
# Delay (assembly loops only, no hardware timer):
#   inner loop = 3 instructions (addi, beq, beq) = 3 cycles per pass
#   one count step = OUTER_CNT * (INNER_CNT * 3 + 3) cycles   (1 cycle = 1 us at 1 MHz)
#   OUTER_CNT=333, INNER_CNT=1000  ->  333 * 3003 = 999,999 cycles  ~ 1.000 s
# Only instructions that already existed in Lab 11 are used (addi, lw, sw, beq).
# ============================================================================
        .equ OUTER_CNT, 333        # simulation image uses 2
        .equ INNER_CNT, 1000       # simulation image uses 3

        addi s1, zero, 768         # s1 = 0x300  switch port
        addi s2, zero, 512         # s2 = 0x200  LED port
input_wait:
        sw   zero, 0(s2)           # LEDs off
wait_loop:
        lw   a0, 0(s1)             # read switches
        beq  a0, zero, wait_loop   # stay here while switches == 0
        sw   a0, 0(s2)             # show captured value
count_loop:
        beq  a0, zero, input_wait  # reached 0 -> back to S0
        addi t2, zero, OUTER_CNT
outer:  addi t1, zero, INNER_CNT
inner:  addi t1, t1, -1
        beq  t1, zero, inner_done
        beq  zero, zero, inner
inner_done:
        addi t2, t2, -1
        beq  t2, zero, delay_done
        beq  zero, zero, outer
delay_done:
        addi a0, a0, -1            # count down
        sw   a0, 0(s2)             # update LEDs
        beq  zero, zero, count_loop
