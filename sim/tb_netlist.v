`timescale 1ns / 1ps
// Gate-level check: drives the netlist Vivado synthesised (sim/run_netlist.ps1 builds it)
// and watches ONLY the LED pins, so it works on the flattened netlist.
//   compiled with -d TASK1 : Task 1 image (task1_fsm_sim.mem)   sw = 3 -> LEDs 3, 2, 1, 0
//   otherwise              : Task 2 image (task2_arith_sim.mem) sw = 0x8543 -> 3, 7, 11, 15, 19, 55, 0xA5A5
//                                                sw = 0x8FFF -> 15, 30, ... 225, 1800, 0xA5A5
module tb_netlist;
    reg         clk = 0, rst = 1;
    reg  [15:0] sw = 16'd0;
    wire [15:0] leds;
    integer     errors = 0, task_no = 2;

    TopLevelProcessor dut (.clk(clk), .rst(rst), .physical_sw(sw), .physical_leds(leds));
`ifdef RTL   // compiled against the RTL instead of the netlist (to check the testbench itself)
  `ifdef TASK1
    defparam dut.MEM_FILE = "task1_fsm_sim.mem";
  `else
    defparam dut.MEM_FILE = "task2_arith_sim.mem";
  `endif
`endif
    always #5 clk = ~clk;

    // record every change of the LED pins
    reg  [15:0] seen [0:63];
    integer     n_seen = 0;
    reg  [15:0] last = 16'd0;
    always @(posedge clk) if (!rst && leds !== last) begin
        if (n_seen < 64) seen[n_seen] = leds;
        n_seen = n_seen + 1; last = leds;
    end

    reg [15:0] want [0:63];
    integer    n_want, i;
    task check(input [255:0] name);
        begin
            if (n_seen < n_want) begin $display("FAIL  %0s: only %0d LED changes, expected %0d", name, n_seen, n_want); errors = errors + 1; end
            else for (i = 0; i < n_want; i = i + 1)
                if (seen[i] !== want[i]) begin
                    $display("FAIL  %0s: LED change %0d = 0x%04h, expected 0x%04h", name, i, seen[i], want[i]); errors = errors + 1;
                end
            if (errors == 0) begin
                $write("PASS  %0s: LEDs", name);
                for (i = 0; i < n_want; i = i + 1) $write(" %0d", seen[i]);
                $display("");
            end
        end
    endtask

    task restart(input [15:0] s);
        begin
            rst = 1; sw = s; n_seen = 0; last = 16'd0;
            repeat (5) @(posedge clk);
            #1 rst = 0;
        end
    endtask

    integer k;
    initial begin
`ifdef TASK1
        task_no = 1;
`endif
        #100;   // glbl GSR pulse
        if (task_no == 1) begin
            want[0] = 3; want[1] = 2; want[2] = 1; want[3] = 0; n_want = 4;
            restart(16'd3);
            wait (n_seen >= n_want || $time > 3_000_000);
            check("Task 1 netlist, sw=3");
        end else begin
            want[0] = 3; want[1] = 7; want[2] = 11; want[3] = 15; want[4] = 19; want[5] = 55; want[6] = 16'hA5A5; n_want = 7;
            restart(16'h8543);
            wait (n_seen >= n_want || $time > 20_000_000);
            check("Task 2 netlist, sw=0x8543");
`ifdef FULL   // second case is ~6 ms of simulated time: slow at gate level, so optional
            for (k = 0; k < 15; k = k + 1) want[k] = 15 * (k + 1);
            want[15] = 1800; want[16] = 16'hA5A5; n_want = 17;
            restart(16'h8FFF);
            wait (n_seen >= n_want || $time > 60_000_000);
            check("Task 2 netlist, sw=0x8FFF");
`endif
        end
        $display("simulated time: %0t ns", $time);
        if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
