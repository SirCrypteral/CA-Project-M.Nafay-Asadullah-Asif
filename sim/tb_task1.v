`timescale 1ns / 1ps
// Course project Task 1: Lab 10 FSM program on the extended processor (unchanged Lab 11 testbench).
// Uses the SIMULATION program image (tiny delay loops).
module tb_task1;
    reg         clk = 0;
    reg         rst;
    reg  [15:0] sw;
    wire [15:0] leds;

    TopLevelProcessor #(.MEM_FILE("task1_fsm_sim.mem")) dut (
        .clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds)
    );

    always #5 clk = ~clk;                       // 100 MHz in simulation

    integer errors = 0;
    integer n;

    // wait until the LEDs show 'value' (timeout in clock cycles)
    task wait_leds(input [15:0] value, input integer timeout);
        begin
            n = 0;
            while (leds !== value && n < timeout) begin
                @(posedge clk); n = n + 1;
            end
            if (leds !== value) begin
                $display("FAIL  timeout waiting for LEDs = %0d (LEDs = %0d)", value, leds);
                errors = errors + 1;
            end else
                $display("PASS  t=%0t  LEDs = %0d   (PC=0x%02h)", $time, leds, dut.pc[7:0]);
        end
    endtask

    initial begin
        sw = 16'd0; rst = 1;
        repeat (2) @(posedge clk);
        #1 rst = 0;

        // ---- idle: switches = 0 -> stays in S0, LEDs off ----
        repeat (30) @(posedge clk);
        if (leds !== 16'd0) begin $display("FAIL  LEDs not 0 while idle"); errors = errors + 1; end
        else $display("PASS  idle, LEDs = 0");

        // ---- countdown from 3; switches ignored while counting ----
        sw = 16'd3;
        wait_leds(16'd3, 200);        // captured value shown
        sw = 16'd9;                   // must be ignored during countdown
        wait_leds(16'd2, 500);
        wait_leds(16'd1, 500);
        sw = 16'd0;                   // back to zero so FSM returns to S0 and waits
        wait_leds(16'd0, 500);
        repeat (60) @(posedge clk);
        if (leds !== 16'd0) begin $display("FAIL  LEDs changed after countdown ended"); errors = errors + 1; end
        else $display("PASS  countdown finished, FSM back in input-waiting (LEDs = 0)");

        // ---- reset during a countdown ----
        sw = 16'd5;
        wait_leds(16'd5, 200);
        wait_leds(16'd4, 500);        // counting...
        sw = 16'd0;
        rst = 1;                      // press reset mid-countdown
        #2;
        if (leds !== 16'd0) begin $display("FAIL  reset did not clear LEDs"); errors = errors + 1; end
        else $display("PASS  reset cleared LEDs immediately");
        @(posedge clk); #1;
        if (dut.pc !== 32'd0) begin $display("FAIL  PC not 0 after reset (PC=%0d)", dut.pc); errors = errors + 1; end
        else $display("PASS  PC = 0 after reset");
        rst = 0;
        repeat (200) @(posedge clk);
        if (leds !== 16'd0) begin $display("FAIL  FSM did not stay in S0 after reset"); errors = errors + 1; end
        else $display("PASS  FSM waiting in S0 after reset");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end

    initial begin #2000000; $display("FAIL  global timeout"); $finish; end

    initial begin
        $dumpfile("tb_task1.vcd");
        $dumpvars(0, tb_task1);
    end
endmodule