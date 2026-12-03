# Non-project build: synthesis -> implementation -> timing/utilisation reports -> bitstream.
# Needs no board.  Usage (from the project root):
#   vivado -mode batch -source vivado/build_bitstream.tcl -tclargs task2_arith.mem
#   vivado -mode batch -source vivado/build_bitstream.tcl -tclargs task1_fsm.mem
set root    [file normalize [file join [file dirname [info script]] ..]]
set PROGRAM [expr {[llength $argv] > 0 ? [lindex $argv 0] : "task2_arith.mem"}]
set name    [file rootname $PROGRAM]
set out     [file join $root build_vivado $name]
file mkdir $out
cd $out
file copy -force [file join $root mem $PROGRAM] $out     ;# $readmemh looks in the run directory

set_part xc7a35tcpg236-1
read_verilog [glob $root/rtl/*.v]
read_mem     [file join $out $PROGRAM]
read_xdc     [file join $root constraints basys3.xdc]

synth_design -top BoardTop -part xc7a35tcpg236-1 -generic "MEM_FILE=$PROGRAM"   ;# no extra quotes: they would become part of the file name
write_checkpoint -force post_synth.dcp
report_utilization    -file utilization_synth.rpt
report_methodology    -file methodology.rpt
report_drc            -file drc_synth.rpt

opt_design
place_design
route_design
write_checkpoint -force post_route.dcp
report_timing_summary -max_paths 10 -file timing_summary.rpt
report_utilization    -file utilization_impl.rpt
report_drc            -file drc_impl.rpt
report_clocks         -file clocks.rpt

write_bitstream -force [file join $out BoardTop_$name.bit]
puts "BUILD DONE: [file join $out BoardTop_$name.bit]"
