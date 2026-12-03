#!/bin/sh
# Re-assemble every program image.  Usage: sh build_mem.sh
cd "$(dirname "$0")"
python3 tools/asm.py asm/task1_fsm.s -o mem/task1_fsm.mem     -l mem/task1_fsm.lst     --title "Task 1 FSM - board image (1 MHz, ~1 s per count)"
python3 tools/asm.py asm/task1_fsm.s -o mem/task1_fsm_sim.mem -l mem/task1_fsm_sim.lst -D OUTER_CNT=2 -D INNER_CNT=3 --title "Task 1 FSM - simulation image (tiny delay)"
python3 tools/asm.py asm/task2_fib.s -o mem/task2_fib.mem     -l mem/task2_fib.lst     --labels sim/task2_labels.vh --title "Task 2a Fibonacci - board image (1 MHz)"
python3 tools/asm.py asm/task2_fib.s -o mem/task2_fib_sim.mem -l mem/task2_fib_sim.lst -D DLY_HI=0 -D DLY_LO=3 --title "Task 2a Fibonacci - simulation image (tiny delay)"
python3 tools/asm.py asm/isa_test.s  -o mem/isa_test.mem      -l mem/isa_test.lst      --labels sim/isa_labels.vh --title "Instruction self-test"
python3 tools/asm.py asm/task2_fib.s -o mem/task2_fib_clamp_sim.mem -l mem/task2_fib_clamp_sim.lst -D MAXN=6 -D DLY_HI=0 -D DLY_LO=3 --title "Task 2a Fibonacci - clamp test image (MAXN=6)"
python3 tools/asm.py asm/task2_arith.s -o mem/task2_arith.mem     -l mem/task2_arith.lst     --labels sim/arith_labels.vh --title "Task 2a/2b arithmetic sequence - board image (1 MHz, 0.5 s per unit)"
python3 tools/asm.py asm/task2_arith.s -o mem/task2_arith_sim.mem -l mem/task2_arith_sim.lst -D DLY_HI=0 -D DLY_LO=3 --title "Task 2a arithmetic sequence - simulation image (tiny delay)"
