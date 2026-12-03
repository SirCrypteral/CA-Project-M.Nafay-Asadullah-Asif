`timescale 1ns / 1ps
// Short Task 2a run (n = 6, then n = 3) that dumps the signals used for the report waveforms.
module tb_task2_wave;
    reg         clk = 0, rst = 1;
    reg  [15:0] sw = 16'd0;
    wire [15:0] leds;
    wire [31:0] pc = dut.pc, instr = dut.instruction;
    wire [31:0] sp = dut.RF.RF[2], ra = dut.RF.RF[1], a0 = dut.RF.RF[10];
    TopLevelProcessor #(.MEM_FILE("task2_fib_sim.mem")) dut (
        .clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds)
    );
    always #5 clk = ~clk;
    initial begin
        repeat (2) @(posedge clk); #1 rst = 0;
        repeat (10) @(posedge clk);
        sw = 16'd6;
        wait (leds === 16'd8); repeat (60) @(posedge clk);
        sw = 16'd0;
        repeat (40) @(posedge clk);
        sw = 16'd3;
        wait (leds === 16'd2); repeat (80) @(posedge clk);
        sw = 16'd0; repeat (20) @(posedge clk);
        $finish;
    end
    initial begin #3000000; $finish; end
    initial begin $dumpfile("tb_task2_wave.vcd"); $dumpvars(0, tb_task2_wave); end
endmodule
