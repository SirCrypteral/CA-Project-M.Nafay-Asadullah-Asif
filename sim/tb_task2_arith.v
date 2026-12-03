`timescale 1ns / 1ps
// Course project Task 2a: loop-based arithmetic sequence (asm/task2_arith.s) on the extended processor.
// Per (a,d,n) case the testbench checks, in order:
//   * the LED values written by show_value: term_0 .. term_(n_eff-1), then the sum, then 0xA5A5   (blt/lui/ori visible)
//   * exactly n_eff + 2 LED writes   (blt loop runs n_eff times; n field 0 is treated as 1)
//   * the inputs are latched: switches changed during the run do not influence it
//   * sp returns to 0x200, deepest stack = 28 bytes (24 B run_sequence frame + 4 B show_value frame)
//   * sentinels in s0..s4 and the constants in s5..s8 survive the whole run (callee-saved registers preserved)
//   * the LEDs are 0 and no LED write happens while START (sw[15]) is 0
module tb_task2_arith;
    `include "arith_labels.vh"
    reg         clk = 0, rst = 1;
    reg  [15:0] sw = 16'd0;
    wire [15:0] leds;
    integer     errors = 0, checks = 0;

    TopLevelProcessor #(.MEM_FILE("task2_arith_sim.mem")) dut (
        .clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds)
    );
    always #5 clk = ~clk;

    // ---- monitors -------------------------------------------------------------------------------------------------
    reg  [31:0] prev_pc = 32'hFFFFFFFF;
    reg  [15:0] seen [0:63];
    integer     n_seen = 0;
    reg  [31:0] min_sp = 32'd512;
    always @(negedge clk) begin
        if (!rst) begin
            // the 'sw a0, 0(t1)' of show_value sits 4 instructions after L_show_value: pc has just moved on to sv_wait
            if (dut.pc === L_sv_wait && prev_pc === L_show_value + 32'd12) begin
                if (n_seen < 64) seen[n_seen] = leds;
                n_seen = n_seen + 1;
            end
            if (dut.RF.RF[2] !== 32'bx && dut.RF.RF[2] < min_sp) min_sp = dut.RF.RF[2];
        end
        prev_pc = dut.pc;
    end

    task fail(input [255:0] what);
        begin $display("FAIL  %0s", what); errors = errors + 1; end
    endtask

    task expect_eq(input [31:0] got, input [31:0] want, input [255:0] what);
        begin
            checks = checks + 1;
            if (got !== want) begin $display("FAIL  %0s: got %0d (0x%0h), expected %0d (0x%0h)", what, got, got, want, want); errors = errors + 1; end
        end
    endtask

    task check_registers(input [255:0] when_);
        begin
            expect_eq(dut.RF.RF[2],  32'd512, "sp");
            expect_eq(dut.RF.RF[8],  32'h101, "s0 sentinel");
            expect_eq(dut.RF.RF[9],  32'h202, "s1 sentinel");
            expect_eq(dut.RF.RF[18], 32'h303, "s2 sentinel");
            expect_eq(dut.RF.RF[19], 32'h404, "s3 sentinel");
            expect_eq(dut.RF.RF[20], 32'h505, "s4 sentinel");
            expect_eq(dut.RF.RF[21], 32'd512, "s5 LED port");
            expect_eq(dut.RF.RF[22], 32'd768, "s6 switch port");
            expect_eq(dut.RF.RF[23], 32'd15,  "s7 field mask");
            expect_eq(dut.RF.RF[24], 32'h8000,"s8 START mask");
        end
    endtask

    // ---- one test case ------------------------------------------------------------------------------------------------
    integer i, term, sum, n_eff, errs_before;
    task run_case(input [3:0] a, input [3:0] d, input [3:0] n);
        begin
            errs_before = errors;
            n_eff = (n == 0) ? 1 : n;
            while (dut.pc !== L_wait_start) @(posedge clk);
            repeat (3) @(posedge clk);
            n_seen = 0; min_sp = 32'd512;
            sw = {1'b0, 3'b000, n, d, a};                       // START = 0 : nothing may happen
            repeat (40) @(posedge clk);
            expect_eq(leds, 16'd0, "LEDs 0 while START = 0");
            expect_eq(n_seen, 0, "no LED write while START = 0");
            sw = {1'b1, 3'b000, n, d, a};                       // START = 1
            while (dut.pc !== L_n_ok) @(posedge clk);           // inputs have been latched into a0..a2
            sw = 16'h7ABC;                                      // junk, START = 0: must be ignored during the run
            while (dut.pc !== L_idle) @(posedge clk);           // run finished
            @(posedge clk); @(posedge clk);
            // ---- check the LED sequence ----
            expect_eq(n_seen, n_eff + 2, "number of LED writes (n terms + sum + pattern)");
            term = a; sum = 0;
            for (i = 0; i < n_eff; i = i + 1) begin
                if (seen[i] !== term[15:0]) begin $display("FAIL  term %0d: LEDs = %0d, expected %0d", i, seen[i], term); errors = errors + 1; end
                checks = checks + 1;
                sum = sum + term; term = term + d;
            end
            expect_eq(seen[n_eff],     sum,    "sum shown on LEDs");
            expect_eq(seen[n_eff + 1], 16'hA5A5, "pattern 0xA5A5 shown on LEDs");
            expect_eq(512 - min_sp, 32'd28, "deepest stack (bytes)");
            check_registers("after run");
            while (dut.pc !== L_wait_start) @(posedge clk);
            expect_eq(leds, 16'd0, "LEDs back to 0 in idle");
            if (errors == errs_before)
                $display("PASS  sw=0x%04h (a=%0d d=%0d n=%0d%0s): terms ... last=%0d, sum=%0d, 0xA5A5, sp=0x200, stack=%0d B",
                         {1'b1, 3'b000, n, d, a}, a, d, n, (n == 0) ? "->1" : "", term - d, sum, 512 - min_sp);
            else $display("FAIL  sw=0x%04h (a=%0d d=%0d n=%0d)", {1'b1, 3'b000, n, d, a}, a, d, n);
        end
    endtask

    initial begin
        repeat (2) @(posedge clk); #1 rst = 0;
        //        a   d   n
        run_case( 3,  4,  5);          // worked example: 3,7,11,15,19  sum 55
        run_case( 1,  0,  6);          // d = 0: constant sequence 1,1,1,1,1,1  sum 6
        run_case( 7,  2,  1);          // n = 1: single term
        run_case( 0,  1, 15);          // n = 15: 0..14, sum 105
        run_case(15, 15, 15);          // maximum: last term 225, sum 1800
        run_case( 5,  3,  0);          // n field = 0 treated as 1: single term 5
        run_case( 0,  0,  3);          // all zero: 0,0,0 sum 0 (LED write count still proves blt ran 3 times)
        run_case( 9,  6,  2);          // 9, 15 sum 24
        if (errors == 0) $display("ALL TESTS PASSED  (%0d checks)", checks); else $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
    initial begin #50000000; $display("FAIL  global timeout"); $finish; end
endmodule
