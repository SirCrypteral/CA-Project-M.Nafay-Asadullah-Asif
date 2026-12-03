`timescale 1ns / 1ps
// Board-level check: the real BoardTop (100 MHz -> 1 MHz divider, BUFG, button debounce and
// reset synchroniser) running the real BOARD images (task1_fsm.mem / task2_arith.mem, full-length
// delay loops), so the LED timing is checked in real seconds, exactly as it will look on the Basys 3.
// Needs the Xilinx BUFG model: compile with glbl.v and elaborate with -L unisims_ver
// (sim/run_board.ps1 does this).
//   compiled with -d TASK1 : Task 1  - power-up, sw=3 countdown 3,2,1,0 at 1 s steps,
//                                      a 1 ms button glitch is ignored, a real press resets,
//                                      the CPU restarts after release
//   otherwise              : Task 2b - sw=0x8543 -> 3,7,11,15,19 (0.5 s each), 55 (2 s), 0xA5A5 (1 s), 0
module tb_board;
    reg         clk = 0, pbin = 0;
    reg  [15:0] sw = 16'd0;
    wire [15:0] leds;

`ifdef NETLIST   // post-route netlist of the bitstream build (sim/run_postroute.ps1): program image is built in
    BoardTop dut (.clk(clk), .pbin(pbin), .physical_sw(sw), .physical_leds(leds));
`elsif TASK1
    BoardTop #(.MEM_FILE("task1_fsm.mem"))   dut (.clk(clk), .pbin(pbin), .physical_sw(sw), .physical_leds(leds));
`else
    BoardTop #(.MEM_FILE("task2_arith.mem")) dut (.clk(clk), .pbin(pbin), .physical_sw(sw), .physical_leds(leds));
`endif
    always #5 clk = ~clk;                        // 100 MHz board oscillator

    localparam real MS = 1.0e6, US = 1.0e3;      // in ns (timescale unit)

    integer errors = 0, i;
    real    t_ref, d;

    // ---------------- log every LED change with its time ----------------
    reg  [15:0] lv [0:63];
    real        lt [0:63];
    integer     nl = 0;
    reg         logging = 0;
    always @(leds) if (logging) begin
        if (nl < 64) begin lv[nl] = leds; lt[nl] = $realtime; end
        nl = nl + 1;
        if (^leds === 1'bx) begin $display("FAIL  LEDs went X/Z at %0.3f ms", $realtime / MS); errors = errors + 1; end
    end

    // wait until at least n LED changes are logged, or give up after max_ns
    task wait_changes(input integer n, input real max_ns);
        real deadline;
        begin
            deadline = $realtime + max_ns;
            while (nl < n && $realtime < deadline) #(1 * US);
        end
    endtask

    task expect_val(input integer idx, input [15:0] v, input [255:0] what);
        begin
            if (nl <= idx) begin
                $display("FAIL  %0s: LED change %0d never happened (only %0d changes)", what, idx, nl); errors = errors + 1;
            end else if (lv[idx] !== v) begin
                $display("FAIL  %0s: LED change %0d = 0x%04h, expected 0x%04h", what, idx, lv[idx], v); errors = errors + 1;
            end
        end
    endtask

    // check that an interval (ns) is within +/-tol (fraction) of want (ns)
    task expect_interval(input real got, input real want, input real tol, input [255:0] what);
        begin
            if (got < want * (1.0 - tol) || got > want * (1.0 + tol)) begin
                $display("FAIL  %0s: %0.3f ms, expected %0.3f ms +/-%0.1f%%", what, got / MS, want / MS, tol * 100.0); errors = errors + 1;
            end else
                $display("PASS  %0s: %0.3f ms", what, got / MS);
        end
    endtask

`ifdef TASK1
    // ======================================== Task 1 ========================================
    initial begin
        #(20 * US);                                       // power-up reset (rst_sync starts at 11)
        if (leds !== 16'd0) begin $display("FAIL  power-up: LEDs = 0x%04h, expected 0", leds); errors = errors + 1; end
        else $display("PASS  power-up: LEDs = 0 with switches = 0");
        logging = 1;

        // A: idle with switches = 0 -> LEDs stay 0
        #(2 * MS);
        if (nl != 0) begin $display("FAIL  idle: LEDs changed with switches = 0"); errors = errors + 1; end
        else $display("PASS  idle: LEDs stay 0 for 2 ms with switches = 0");

        // B: sw = 3 -> 3, 2, 1, 0 one second apart; switches cleared at 0.3 s (ignored while counting)
        nl = 0; sw = 16'd3; t_ref = $realtime;
        #(300 * MS) sw = 16'd0;
        wait_changes(4, 3500 * MS);
        expect_val(0, 3, "countdown"); expect_val(1, 2, "countdown");
        expect_val(2, 1, "countdown"); expect_val(3, 0, "countdown");
        if (nl >= 4) begin
            d = lt[0] - t_ref;
            if (d > 20 * US) begin $display("FAIL  capture: LEDs showed 3 after %0.3f us", d / US); errors = errors + 1; end
            else $display("PASS  capture: LEDs = 3 within %0.1f us of setting sw = 3", d / US);
            for (i = 0; i < 3; i = i + 1)
                expect_interval(lt[i + 1] - lt[i], 1000 * MS, 0.01, "count step (1 s)");
        end
        #(200 * MS);
        if (nl != 4) begin $display("FAIL  after countdown: LEDs changed again (%0d changes)", nl); errors = errors + 1; end
        else $display("PASS  countdown ended, LEDs stay 0 (back in S0)");

        // C: start a count of 5, then a 1 ms button glitch (shorter than the ~5.2 ms debounce) -> ignored
        nl = 0; sw = 16'd5;
        wait_changes(1, 1 * MS);
        expect_val(0, 5, "count of 5 starts");
        sw = 16'd0;
        #(100 * MS) pbin = 1; #(1 * MS) pbin = 0;
        #(20 * MS);
        if (nl != 1) begin $display("FAIL  debounce: a 1 ms glitch changed the LEDs (0x%04h)", leds); errors = errors + 1; end
        else $display("PASS  debounce: 1 ms button glitch ignored, LEDs still 5");

        // D: real press (30 ms) -> LEDs cleared about one debounce time (2^19 x 10 ns = 5.24 ms) after the press
        nl = 0; pbin = 1; t_ref = $realtime;
        wait_changes(1, 20 * MS);
        expect_val(0, 0, "reset press");
        if (nl >= 1) begin
            d = lt[0] - t_ref;
            if (d < 5.0 * MS || d > 5.6 * MS) begin $display("FAIL  reset press: LEDs cleared after %0.3f ms, expected ~5.25 ms", d / MS); errors = errors + 1; end
            else $display("PASS  reset press: LEDs cleared %0.3f ms after the button went down", d / MS);
        end
        // switches set while held in reset must NOT show until the button is released
        sw = 16'd2;
        #(25 * MS);
        if (nl != 1) begin $display("FAIL  held in reset: LEDs changed while the button was down"); errors = errors + 1; end
        else $display("PASS  held in reset: LEDs stay 0 while the button is down");
        nl = 0; pbin = 0; t_ref = $realtime;
        wait_changes(1, 20 * MS);
        expect_val(0, 2, "restart after release");
        if (nl >= 1) begin
            d = lt[0] - t_ref;
            if (d < 5.0 * MS || d > 5.6 * MS) begin $display("FAIL  restart: LEDs = 2 after %0.3f ms, expected ~5.25 ms", d / MS); errors = errors + 1; end
            else $display("PASS  restart after release: program runs again, LEDs = 2 after %0.3f ms", d / MS);
        end

        finish;
    end
`else
    // ======================================== Task 2b ========================================
    reg  [15:0] want_v [0:7];
    real        want_t [0:6];
    initial begin
        want_v[0] = 3;  want_v[1] = 7;  want_v[2] = 11; want_v[3] = 15;
        want_v[4] = 19; want_v[5] = 55; want_v[6] = 16'hA5A5; want_v[7] = 0;
        for (i = 0; i < 5; i = i + 1) want_t[i] = 500 * MS;   // each term 0.5 s
        want_t[5] = 2000 * MS;                                 // sum 2 s
        want_t[6] = 1000 * MS;                                 // pattern 1 s

        #(20 * US);
        if (leds !== 16'd0) begin $display("FAIL  power-up: LEDs = 0x%04h, expected 0", leds); errors = errors + 1; end
        else $display("PASS  power-up: LEDs = 0 with START = 0");
        logging = 1;

        // START = 0 but other switches set -> must stay idle
        sw = 16'h0543;
        #(2 * MS);
        if (nl != 0) begin $display("FAIL  idle: LEDs changed with START = 0"); errors = errors + 1; end
        else $display("PASS  idle: LEDs stay 0 while START (sw[15]) = 0");

        // a = 3, d = 4, n = 5, START = 1; START dropped at 0.2 s (inputs are latched at the start)
        nl = 0; sw = 16'h8543; t_ref = $realtime;
        #(200 * MS) sw = 16'h0000;
        wait_changes(8, 6000 * MS);
        for (i = 0; i < 8; i = i + 1) expect_val(i, want_v[i], "Task 2b sequence");
        if (nl >= 8) begin
            d = lt[0] - t_ref;
            if (d > 50 * US) begin $display("FAIL  start: first term after %0.3f us", d / US); errors = errors + 1; end
            else $display("PASS  start: LEDs = 3 within %0.1f us of START", d / US);
            for (i = 0; i < 5; i = i + 1) expect_interval(lt[i + 1] - lt[i], want_t[i], 0.01, "term shown (0.5 s)");
            expect_interval(lt[6] - lt[5], want_t[5], 0.01, "sum 55 shown (2 s)");
            expect_interval(lt[7] - lt[6], want_t[6], 0.01, "0xA5A5 shown (1 s)");
            $write("PASS  LED sequence:");
            for (i = 0; i < 8; i = i + 1) $write(" %0d", lv[i]);
            $display("   (0x%04h = pattern)", lv[6]);
        end
        #(200 * MS);
        if (nl != 8) begin $display("FAIL  after pattern: LEDs changed again (%0d changes)", nl); errors = errors + 1; end
        else $display("PASS  back to idle, LEDs stay 0 with START = 0");

        finish;
    end
`endif

    task finish;
        begin
            $display("simulated time: %0.3f s", $realtime / 1.0e9);
            if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d TEST(S) FAILED", errors);
            $finish;
        end
    endtask
endmodule
