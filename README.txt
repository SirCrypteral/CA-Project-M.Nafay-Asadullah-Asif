Course Project: Assembly-Level Execution on an Integrated RISC-V Processor
CE/CS 321L Computer Architecture Lab, Section T-2
Asadullah Bin Masood (am11349), Muhammad Nafay Abdul Ghani (ma11711), Muhammad Asif (ma11974)

Single-cycle RISC-V processor (Lab 11) on the Basys 3 board (xc7a35tcpg236-1), running at a 1 MHz
processor clock (100 MHz board clock divided by 100). Three new instructions were added: lui, ori, blt.

  Task 1   - Lab 10 FSM program: countdown on the LEDs (asm/task1_fsm.s)
  Task 2a  - arithmetic sequence program using the stack and lui/ori/blt (asm/task2_arith.s)
  Task 2b  - the Task 2a program running on the FPGA

The full description is in docs/Course_Project_Report.pdf.


FOLDERS
-------
rtl/          Verilog sources. BoardTop.v is the FPGA top, TopLevelProcessor.v is the processor.
asm/          Assembly sources (task1_fsm.s, task2_arith.s, isa_test.s, task2_fib.s).
mem/          Assembled program images (.mem) and listings (.lst).
              *_sim.mem files have very short delays and are for simulation only.
sim/          Self-checking testbenches and the scripts that run them.
constraints/  basys3.xdc (pins, 100 MHz clock, 1 MHz generated clock).
vivado/       create_project.tcl (Vivado GUI project), build_bitstream.tcl (command-line build).
bitstreams/   Ready-to-program bitstreams for Task 1 and Task 2b.
tools/        asm.py (RV32I assembler used to make the .mem files), plot_waves.py.
docs/         Project report (PDF).


EXTRA INSTRUCTIONS AND MODULES CHANGED
--------------------------------------
lui   immGen (U-type immediate), MainControl (new Lui signal), TopLevelProcessor (LUIMUX sets ALU input A to 0)
ori   ALUControl (ALUOp 11 with funct3 110 selects the ALU's OR)
blt   alu (new signed less-than output LT), BranchControl (new module), TopLevelProcessor

bne, jal, jalr and bge were also added because the programs need them, but they are not counted
as the three extra instructions.

Memory map (accessed only with lw/sw):
  0x000 - 0x1FF  data memory (stack starts at 0x200 and grows down)
  0x200          LEDs (write)
  0x300          switches (read)


RUNNING ON THE BOARD
--------------------
Program a bitstream with Vivado: Open Hardware Manager > Open Target > Auto Connect > Program Device.
  Task 1:   bitstreams/BoardTop_task1_fsm.bit
  Task 2b:  bitstreams/BoardTop_task2_arith.bit

Reset is the centre button (btnC).

Task 1:
  Set the switches to a non-zero number n. The LEDs show n and count down to 0, one step per second,
  then the program waits for new input. Switches are ignored while counting, so set them back to 0
  during the countdown, otherwise it starts again from the switch value when it reaches 0.

Task 2b:
  sw[3:0] = a (first term), sw[7:4] = d (difference), sw[11:8] = n (number of terms, 0 counts as 1),
  then raise sw[15] (START) last. The LEDs show the n terms a, a+d, a+2d, ... (0.5 s each),
  then their sum (2 s), then the pattern 0xA5A5 (1 s), then go back to 0.
  Lower sw[15] during the run, otherwise it starts again after the pattern.
  Example: switches = 0x8543 (a = 3, d = 4, n = 5) -> 3, 7, 11, 15, 19, then 55, then 0xA5A5.


BUILDING THE BITSTREAMS (Vivado 2020.1)
---------------------------------------
Method 1 - command line, run from this folder:
  vivado -mode batch -source vivado/build_bitstream.tcl -tclargs task1_fsm.mem
  vivado -mode batch -source vivado/build_bitstream.tcl -tclargs task2_arith.mem
  Output: build_vivado/<program>/BoardTop_<program>.bit, plus timing, utilisation and DRC reports.

Method 2 - Vivado GUI project:
  vivado -mode batch -source vivado/create_project.tcl
  Open vivado_project/ca_project.xpr, then Run Synthesis > Run Implementation > Generate Bitstream.
  The program is chosen by PROGRAM at the top of create_project.tcl (default task2_arith.mem).

Method 3 - by hand:
  Part xc7a35tcpg236-1. Add all files in rtl/, the program image (mem/task1_fsm.mem or
  mem/task2_arith.mem) and constraints/basys3.xdc. Top module = BoardTop.
  Set the generic MEM_FILE to the image name WITHOUT quote marks, e.g. MEM_FILE=task2_arith.mem.
  (Vivado 2020.1 keeps quote marks as part of the file name, the instruction memory is then empty
  and the board does nothing.)

After synthesis the log must contain: $readmem data file '<program>.mem' is read successfully


SIMULATION
----------
All testbenches check themselves and print PASS/FAIL and ALL TESTS PASSED.

Vivado GUI (project from create_project.tcl):
  Simulation Sources > sim_1 > right-click a testbench > Set as Top, then Run Behavioral Simulation.
  Vivado stops at 1000 ns by default: type "run all" in the Tcl Console to finish the test.
  Testbenches: pc_datapath_tb, tb_isa, tb_task1, tb_task2_arith, tb_task2, tb_task2_clamp
  Waveform views: tb_task2_arith_wave (Task 2a), tb_task2_wave (Fibonacci).

Vivado xsim from PowerShell, run from this folder (the scripts expect Vivado in
D:\Xilinx\Vivado\2020.1; change $vbin at the top of each script if it is elsewhere):
  powershell -ExecutionPolicy Bypass -File sim\run_xsim.ps1       all 6 testbenches (a few minutes)
  powershell -ExecutionPolicy Bypass -File sim\run_netlist.ps1    gate-level netlist of the processor
  powershell -ExecutionPolicy Bypass -File sim\run_board.ps1      whole BoardTop with the real board
                                                                  programs and timing (about 8 min)
  powershell -ExecutionPolicy Bypass -File sim\run_postroute.ps1  run_board test on the routed design
                                                                  from build_bitstream.tcl (very slow)

Icarus Verilog (iverilog/vvp, from a Unix-style shell):
  sh sim/run_all.sh

Re-assembling the programs (optional, the .mem files are included; needs Python 3):
  sh build_mem.sh


VERIFICATION RESULTS
--------------------
pc_datapath_tb    17/17 PASS
tb_isa            17/17 PASS (lui, ori, blt, bge, bne, jal, jalr, stack)
tb_task1          11/11 PASS
tb_task2_arith    184 checks PASS (8 input cases)
tb_task2, tb_task2_clamp   PASS
Gate-level netlist (Task 1 and Task 2)   PASS
Board level, real timing: Task 1 steps 1.000 s apart, Task 2b terms 0.500 s, sum 2.000 s,
  pattern 1.000 s, reset button debounced   PASS

Build: 0 errors, 0 critical warnings, all timing constraints met.
Resources: 31% LUTs, 42% flip-flops (mostly the data memory), 2 block RAMs.
