`timescale 1ns / 1ps
// Course project Task 2a: recursive Fibonacci with stack on the extended processor.
// For several switch values n the testbench checks: the LEDs echo n, the LEDs then show fib(n),
// the stack pointer returns to 0x200 and the deepest stack frame is exactly max(n,1) * 12 bytes.
module tb_task2;
    `include "task2_labels.vh"
    reg         clk = 0, rst = 1;
    reg  [15:0] sw = 16'd0;
    wire [15:0] leds;
    integer     errors = 0, n_cycles;
    reg  [31:0] min_sp;

    TopLevelProcessor #(.MEM_FILE("task2_fib_sim.mem")) dut (
        .clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds)
    );
    always #5 clk = ~clk;

    always @(posedge clk) if (!rst && dut.RF.RF[2] !== 32'bx && dut.RF.RF[2] != 0 && dut.RF.RF[2] < min_sp) min_sp = dut.RF.RF[2];

    function [31:0] fibref(input integer n);
        integer i; reg [31:0] a, b, t;
        begin a = 0; b = 1; for (i = 0; i < n; i = i + 1) begin t = a + b; a = b; b = t; end fibref = a; end
    endfunction

    task wait_leds(input [15:0] value, input integer timeout);
        begin
            n_cycles = 0;
            while (leds !== value && n_cycles < timeout) begin @(posedge clk); n_cycles = n_cycles + 1; end
            if (leds !== value) begin
                $display("FAIL  timeout waiting for LEDs = %0d (LEDs = %0d)", value, leds); errors = errors + 1;
            end
        end
    endtask

    task run_case(input integer n, input integer n_eff);
        reg [15:0] expect_fib;
        begin
            expect_fib = fibref(n_eff);
            sw = n;
            while (dut.pc !== L_loop) @(posedge clk);           // start of an iteration: 'lw' reads the new switch value
            min_sp = 32'd512;
            wait_leds(n_eff, 200);                              // echo of the (clamped) input
            $display("PASS  sw=%0d : LEDs echo n=%0d   (PC=0x%03h)", n, n_eff, dut.pc[9:0]);
            if (expect_fib != n_eff) wait_leds(expect_fib, 5000000);
            if (leds === expect_fib)
                $display("PASS  sw=%0d : LEDs show fib(%0d) = %0d   (t=%0t ps)", n, n_eff, expect_fib, $time);
            @(posedge clk);
            while (dut.pc !== L_loop) @(posedge clk);           // wait until the iteration is over (back at 'loop')
            if (dut.RF.RF[2] !== 32'd512) begin $display("FAIL  sp not restored (sp=%0d)", dut.RF.RF[2]); errors = errors + 1; end
            else $display("PASS  sp restored to 0x200, deepest stack = %0d bytes (expected %0d)", 512 - min_sp, 12 * (n_eff < 1 ? 1 : n_eff));
            if (512 - min_sp != 12 * (n_eff < 1 ? 1 : n_eff)) begin $display("FAIL  stack depth"); errors = errors + 1; end
            repeat (4) @(posedge clk);
        end
    endtask

    integer from_c, to_c, k;
    integer case_n   [0:6];
    integer case_eff [0:6];
    initial begin
        case_n[0] = 0;   case_eff[0] = 0;
        case_n[1] = 1;   case_eff[1] = 1;
        case_n[2] = 2;   case_eff[2] = 2;
        case_n[3] = 5;   case_eff[3] = 5;
        case_n[4] = 10;  case_eff[4] = 10;
        case_n[5] = 20;  case_eff[5] = 20;
        case_n[6] = 100; case_eff[6] = 24;                      // larger than MAXN -> clamped to 24 (bge)
        from_c = 0; to_c = 5;                                   // case 6 (n = 24) is long: run with +FROM=6 +TO=6
        if ($value$plusargs("FROM=%d", from_c)) ;
        if ($value$plusargs("TO=%d", to_c)) ;
        min_sp = 32'd512;
        repeat (2) @(posedge clk); #1 rst = 0;
        for (k = from_c; k <= to_c; k = k + 1) run_case(case_n[k], case_eff[k]);
        if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
    initial begin #400000000; $display("FAIL  global timeout"); $finish; end
endmodule
