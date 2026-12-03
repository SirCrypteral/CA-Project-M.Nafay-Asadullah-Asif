#!/bin/sh
# Run all simulations with Icarus Verilog (iverilog + vvp).  Usage: sh sim/run_all.sh
set -e
cd "$(dirname "$0")/.."
mkdir -p build && cd build
cp ../mem/*.mem .
RTL=$(ls ../rtl/*.v | grep -v BoardTop)
iverilog -g2005 -o pc.vvp  $RTL ../sim/pc_datapath_tb.v && vvp pc.vvp   | tail -22
iverilog -g2005 -o isa.vvp -I ../sim $RTL ../sim/tb_isa.v && vvp isa.vvp  | tail -30
iverilog -g2005 -o t1.vvp  $RTL ../sim/tb_task1.v && vvp t1.vvp         | tail -14
iverilog -g2005 -o t2.vvp  -I ../sim $RTL ../sim/tb_task2.v && vvp t2.vvp | tail -40   # cases n = 0,1,2,5,10,20 (about 1 minute)
iverilog -g2005 -o ar.vvp  -I ../sim $RTL ../sim/tb_task2_arith.v && vvp ar.vvp | tail -12   # arithmetic sequence: 8 (a,d,n) cases
iverilog -g2005 -o cl.vvp  $RTL ../sim/tb_task2_clamp.v && vvp cl.vvp | tail -4
# optional, ~7 min: vvp t2.vvp +FROM=6 +TO=6   (switches = 100 -> clamped to 24, fib(24) = 46368)
iverilog -g2005 -o aw.vvp  $RTL ../sim/tb_task2_arith_wave.v && vvp aw.vvp > /dev/null   # VCD for the report waveform
iverilog -g2005 -o w2.vvp  $RTL ../sim/tb_task2_wave.v && vvp w2.vvp > /dev/null         # VCD for the Fibonacci waveform
iverilog -g2005 -o board.vvp ../rtl/*.v ../sim/unisim_stub.v && echo "BoardTop lint: OK"
