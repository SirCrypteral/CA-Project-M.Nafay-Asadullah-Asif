`timescale 1ns / 1ps
// Short arithmetic-sequence run (a=3, d=4, n=5, switches 0x8543) that dumps the signals used for the report waveform.
module tb_task2_arith_wave;
    reg         clk = 0, rst = 1;
    reg  [15:0] sw = 16'd0;
    wire [15:0] leds;
    wire [31:0] pc = dut.pc, sp = dut.RF.RF[2], term = dut.RF.RF[8], i = dut.RF.RF[19], sum = dut.RF.RF[20];
    TopLevelProcessor #(.MEM_FILE("task2_arith_sim.mem")) dut (
        .clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds)
    );
    always #5 clk = ~clk;
    initial begin
        repeat (2) @(posedge clk); #1 rst = 0;
        repeat (20) @(posedge clk);
        sw = 16'h8543;                                    // START, n = 5, d = 4, a = 3
        wait (leds === 16'hA5A5);
        sw = 16'h0000;
        repeat (60) @(posedge clk);
        $finish;
    end
    initial begin #3000000; $finish; end
    initial begin $dumpfile("tb_task2_arith_wave.vcd"); $dumpvars(0, tb_task2_arith_wave); end
endmodule
