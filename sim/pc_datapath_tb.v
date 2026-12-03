`timescale 1ns / 1ps
// Lab 11 - Task 1 testbench: PC update datapath + immediate generation (extended for the course project)
module pc_datapath_tb;
    reg         clk = 0;
    reg         reset;
    reg         PCSrc;
    reg  [31:0] instr;           // instruction fed to immGen

    wire [31:0] pc, pcPlus4, branchTarget, pcNext, imm;

    // ---- PC update datapath (Task 1 modules connected together) ----
    ProgramCounter PC  (.clk(clk), .reset(reset), .pcNext(pcNext), .pc(pc));
    pcAdder        ADD4(.pc(pc), .pcPlus4(pcPlus4));
    immGen         IMM (.instruction(instr), .imm(imm));
    branchAdder    BADD(.pc(pc), .imm(imm), .branchTarget(branchTarget));
    mux2           MUX (.d0(pcPlus4), .d1(branchTarget), .sel(PCSrc), .y(pcNext));

    always #5 clk = ~clk;        // 10 ns period

    integer errors = 0;

    task check_pc(input [31:0] expected, input [639:0] label);
        begin
            if (pc !== expected) begin
                $display("FAIL  %0s : pc=0x%08h expected 0x%08h", label, pc, expected);
                errors = errors + 1;
            end else
                $display("PASS  %0s : pc=0x%08h", label, pc);
        end
    endtask

    task check_imm(input [31:0] instruction, input [31:0] expected, input [639:0] label);
        begin
            instr = instruction;
            #5;                         // let immGen settle (hold each value for one clock)
            if (imm !== expected) begin
                $display("FAIL  %0s : imm=0x%08h (%0d) expected 0x%08h (%0d)",
                         label, imm, $signed(imm), expected, $signed(expected));
                errors = errors + 1;
            end else
                $display("PASS  %0s : imm=0x%08h (%0d)", label, imm, $signed(imm));
            #5;
        end
    endtask

    initial begin
        // ---------- reset ----------
        instr = 32'd0; PCSrc = 0; reset = 1;
        @(posedge clk); #1;
        reset = 0;
        check_pc(32'h0, "reset -> PC = 0");

        // ---------- (1) PCSrc = 0 : PC increments by 4 ----------
        repeat (4) begin
            @(posedge clk); #1;
        end
        check_pc(32'h10, "PCSrc=0, after 4 clocks PC = 0x10");

        // ---------- (2) PCSrc = 1 : forward branch (beq, offset +16) ----------
        instr = 32'h00628863;    // beq t0,t1,+16
        PCSrc = 1;
        @(posedge clk); #1;
        check_pc(32'h20, "PCSrc=1, beq +16 : 0x10 -> 0x20");
        PCSrc = 0;

        @(posedge clk); #1;
        check_pc(32'h24, "PCSrc=0 again: 0x20 -> 0x24");

        // ---------- (2b) backward branch (bne, offset -8) ----------
        instr = 32'hfe629ce3;    // bne t0,t1,-8
        PCSrc = 1;
        @(posedge clk); #1;
        check_pc(32'h1c, "PCSrc=1, bne -8 : 0x24 -> 0x1c");
        PCSrc = 0;

        // ---------- (3) immediate generation ----------
        check_imm(32'h06400293, 32'd100,       "I-type  addi +100");
        check_imm(32'hf9c00293, -32'sd100,     "I-type  addi -100");
        check_imm(32'h00612623, 32'd12,        "S-type  sw +12");
        check_imm(32'hfe612c23, -32'sd8,       "S-type  sw -8");
        // B-type: output is imm[12:1], i.e. byte offset / 2
        check_imm(32'h00628863, 32'd8,         "B-type  beq +16 -> 8 (x2 in branchAdder)");
        check_imm(32'hfe629ce3, -32'sd4,       "B-type  bne -8  -> -4 (x2 in branchAdder)");

        // ---- added for the course project: U-type (lui) and J-type (jal) ----
        check_imm(32'h123452b7, 32'h12345000,  "U-type  lui 0x12345 -> imm[31:12]");
        check_imm(32'hfffff2b7, 32'hfffff000,  "U-type  lui 0xFFFFF -> 0xFFFFF000");
        // J-type: output is imm[20:1], i.e. byte offset / 2
        check_imm(32'h010000ef, 32'd8,         "J-type  jal +16 -> 8 (x2 in branchAdder)");
        check_imm(32'hff9ff06f, -32'sd4,       "J-type  jal -8  -> -4 (x2 in branchAdder)");
        check_imm(32'h001000ef, 32'd1024,      "J-type  jal +2048 -> 1024");
        // blt / bge use the B-type format
        check_imm(32'hfe53cee3, -32'sd2,       "B-type  blt -4  -> -2");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        #20 $finish;
    end

    // waveform dump (optional, for GTKWave); Vivado ignores it
    initial begin
        $dumpfile("pc_datapath_tb.vcd");
        $dumpvars(0, pc_datapath_tb);
    end
endmodule