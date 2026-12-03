`timescale 1ns / 1ps
// Checks the bge clamp of the Task 2a program using a build with MAXN = 6 (mem/task2_fib_clamp_sim.mem):
// switches = 100 must be clamped to 6, so the LEDs show 6 and then fib(6) = 8.
module tb_task2_clamp;
    reg clk = 0, rst = 1;
    reg [15:0] sw = 16'd0;
    wire [15:0] leds;
    integer errors = 0, c;
    TopLevelProcessor #(.MEM_FILE("task2_fib_clamp_sim.mem")) dut (.clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds));
    always #5 clk = ~clk;
    initial begin
        repeat (2) @(posedge clk); #1 rst = 0;
        sw = 16'd100;
        c = 0; while (leds !== 16'd6 && c < 2000) begin @(posedge clk); c = c + 1; end
        if (leds === 16'd6) $display("PASS  sw=100 clamped: LEDs echo 6 (MAXN)"); else begin $display("FAIL  clamp echo (LEDs=%0d)", leds); errors = errors + 1; end
        c = 0; while (leds !== 16'd8 && c < 5000) begin @(posedge clk); c = c + 1; end
        if (leds === 16'd8) $display("PASS  fib(6) = 8 shown after the clamp"); else begin $display("FAIL  fib(6) (LEDs=%0d)", leds); errors = errors + 1; end
        if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
