# Vivado batch/GUI script:  vivado -mode batch -source vivado/create_project.tcl
# Creates a Basys 3 project from this repository.  Change PROGRAM to choose what the board runs.
set proj_dir [file normalize [file join [file dirname [info script]] .. vivado_project]]
set root     [file normalize [file join [file dirname [info script]] ..]]
set PROGRAM  "task2_arith.mem"      ;# "task1_fsm.mem" for Task 1, "task2_arith.mem" for Tasks 2a/2b

create_project ca_project $proj_dir -part xc7a35tcpg236-1 -force
add_files -norecurse [glob $root/rtl/*.v]
add_files -norecurse [file join $root mem $PROGRAM]          ;# memory image used by instructionMemory
add_files -fileset constrs_1 -norecurse [file join $root constraints basys3.xdc]
add_files -fileset sim_1 -norecurse [glob $root/sim/*.v]
add_files -fileset sim_1 -norecurse [glob $root/mem/*.mem]
add_files -fileset sim_1 -norecurse [glob $root/sim/*.vh]          ;# label files `include-d by the testbenches
set_property include_dirs [file join $root sim] [get_filesets sim_1]
set_property top BoardTop [current_fileset]
set_property generic "MEM_FILE=$PROGRAM" [current_fileset]     ;# no extra quotes: Vivado 2020.1 keeps them as part of the file name -> empty instruction memory
set_property top tb_task2_arith [get_filesets sim_1]          ;# or tb_isa / tb_task1 / pc_datapath_tb / tb_task2
update_compile_order -fileset sources_1
puts "Project created in $proj_dir.  Run Synthesis > Implementation > Generate Bitstream, then program the board."
