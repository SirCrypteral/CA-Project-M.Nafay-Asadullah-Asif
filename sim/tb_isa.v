`timescale 1ns / 1ps
// Course project: self-checking test of the new / added instructions (lui, ori, blt, bge, bne, jal, jalr, stack).
// Runs mem/isa_test.mem (asm/isa_test.s) and checks the final register file contents.
module tb_isa;
    `include "isa_labels.vh"
    reg         clk = 0, rst = 1;
    wire [15:0] leds;
    integer     errors = 0, cycles = 0;
    // convenience wires for the waveform window
    wire [31:0] x1_ra = dut.RF.RF[1], x5_t0 = dut.RF.RF[5], x6_t1 = dut.RF.RF[6], x7_t2 = dut.RF.RF[7];
    wire [31:0] x10_a0 = dut.RF.RF[10], x11_a1 = dut.RF.RF[11], x21_s5 = dut.RF.RF[21];
    wire [31:0] pc = dut.pc, instr = dut.instruction;

    TopLevelProcessor #(.MEM_FILE("isa_test.mem")) dut (
        .clk(clk), .rst(rst), .physical_sw(16'd0), .physical_leds(leds)
    );
    always #5 clk = ~clk;                                   // 100 MHz in simulation

    task check(input [31:0] actual, input [31:0] expected, input [255:0] name);
        begin
            if (actual !== expected) begin
                $display("FAIL  %0s : 0x%08h expected 0x%08h", name, actual, expected);
                errors = errors + 1;
            end else
                $display("PASS  %0s = 0x%08h", name, actual);
        end
    endtask

    initial begin
        repeat (2) @(posedge clk); #1 rst = 0;
        while (dut.pc !== L_done && cycles < 2000) begin @(posedge clk); cycles = cycles + 1; end
        repeat (3) @(posedge clk); #1;
        if (cycles >= 2000) begin $display("FAIL  program never reached 'done'"); errors = errors + 1; end
        else $display("PASS  program reached 'done' after %0d cycles", cycles);

        $display("---- lui / ori ----");
        check(dut.RF.RF[5],  32'h12345000, "lui  x5  (0x12345 << 12)");
        check(dut.RF.RF[6],  32'h12345678, "ori  x6  (x5 | 0x678)");
        check(dut.RF.RF[7],  32'hFFFFF000, "lui  x7  (0xFFFFF << 12)");
        check(dut.RF.RF[28], 32'hFFFFFFFF, "ori  x28 (0 | -1)");
        check(dut.RF.RF[29], 32'hFFFFF0FF, "ori  x29 (x7 | 0x0FF)");
        check(dut.RF.RF[30], 32'h123456F8, "ori  x30 (x6 | 0x0F0, overlapping bits: OR not ADD)");
        $display("---- branches (blt/bge/bne) and loop ----");
        check(dut.RF.RF[10], 32'd14,       "a0 : checks passed");
        check(dut.RF.RF[11], 32'd0,        "a1 : failure code");
        check(dut.RF.RF[21], 32'd15,       "sum 5+4+3+2+1 (bne loop)");
        $display("---- jal / jalr ----");
        check(dut.RF.RF[1],  L_ret_pt,     "jal  x1 link = ret_pt");
        check(dut.RF.RF[15], 32'h55,       "func body executed");
        check(dut.RF.RF[18], L_tgt,        "jal  x18 link = tgt");
        check(dut.RF.RF[20], L_after_jalr, "jalr x20 link (after jalr)");
        $display("---- stack ----");
        check(dut.RF.RF[24], 32'd111,      "lw after sw (stack slot)");
        check(dut.RF.RF[2],  32'd512,      "sp restored to 0x200");
        check(dut.RF.RF[0],  32'd0,        "x0 still zero");
        if (errors == 0) $display("ALL TESTS PASSED"); else $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
    initial begin $dumpfile("tb_isa.vcd"); $dumpvars(0, tb_isa); end
endmodule
