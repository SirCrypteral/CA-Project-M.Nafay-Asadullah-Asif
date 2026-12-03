`timescale 1ns / 1ps
// Single-cycle RISC-V processor (Lab 11) - extended for the course project.
//   Base:  add sub sll srl and or xor, addi, lw, sw, beq
//   Added: bne, jal, jalr           (needed for procedure calls / stack frames)
//   Extra instructions graded in the project:  lui, blt, ori   (+ bge as a free bonus)
//   Memory map: 0x000-0x1FF data memory | 0x200 LEDs (write) | 0x300 switches (read)
module TopLevelProcessor #(
    parameter MEM_FILE = "task1_fsm.mem"
)(
    input         clk,
    input         rst,                 // active high: PC <- 0, registers and LEDs cleared
    input  [15:0] physical_sw,
    output [15:0] physical_leds
);
    wire [31:0] pc, pcPlus4, branchTarget, pcSeq, pcNext, jalrTarget;
    wire [31:0] instruction, imm;
    wire [31:0] readData1, readData2, aluA, aluB, aluResult, memReadData, wbData, writeBack;
    wire [1:0]  ALUOp;
    wire [2:0]  aluCtl;                                  // Lab 9 ALUControl has a 3-bit output
    wire        RegWrite, ALUSrc, MemRead, MemWrite, MemtoReg, Branch, Jump, Jalr, Lui;
    wire        Zero, LT, BranchTaken, PCSrc, LinkSel;

    wire [6:0] opcode = instruction[6:0];
    wire [4:0] rd     = instruction[11:7];
    wire [2:0] funct3 = instruction[14:12];
    wire [4:0] rs1    = instruction[19:15];
    wire [4:0] rs2    = instruction[24:20];
    wire [6:0] funct7 = instruction[31:25];

    // ---------------- next-PC logic ----------------
    BranchControl BCTRL (.Branch(Branch), .funct3(funct3), .Zero(Zero), .LT(LT),
                         .BranchTaken(BranchTaken));
    assign PCSrc      = BranchTaken | Jump;                // conditional branch taken, or jal
    assign jalrTarget = {aluResult[31:1], 1'b0};           // jalr: (rs1 + imm) & ~1

    ProgramCounter PC   (.clk(clk), .reset(rst), .pcNext(pcNext), .pc(pc));
    pcAdder        ADD4 (.pc(pc), .pcPlus4(pcPlus4));
    branchAdder    BADD (.pc(pc), .imm(imm), .branchTarget(branchTarget));
    mux2           PCMUX (.d0(pcPlus4), .d1(branchTarget), .sel(PCSrc), .y(pcSeq));
    mux2           JALRMUX (.d0(pcSeq), .d1(jalrTarget), .sel(Jalr), .y(pcNext));

    // ---------------- fetch / control ----------------
    instructionMemory #(.MEM_FILE(MEM_FILE)) IMEM (.instAddress(pc), .instruction(instruction));

    MainControl CTRL (
        .opcode(opcode), .RegWrite(RegWrite), .ALUSrc(ALUSrc), .MemRead(MemRead),
        .MemWrite(MemWrite), .MemtoReg(MemtoReg), .Branch(Branch), .ALUOp(ALUOp),
        .Jump(Jump), .Jalr(Jalr), .Lui(Lui)
    );
    ALUControl ALUCTRL (.ALUOp(ALUOp), .funct3(funct3), .funct7(funct7), .ALUControl(aluCtl));

    // ---------------- register file / immediate ----------------
    RegisterFile RF (
        .clk(clk), .rst(rst), .WriteEnable(RegWrite), .rs1(rs1), .rs2(rs2), .rd(rd),
        .WriteData(writeBack), .ReadData1(readData1), .ReadData2(readData2)
    );
    immGen IMM (.instruction(instruction), .imm(imm));

    // ---------------- ALU ----------------
    mux2 LUIMUX (.d0(readData1), .d1(32'd0), .sel(Lui), .y(aluA));     // lui: 0 + imm
    mux2 ALUMUX (.d0(readData2), .d1(imm), .sel(ALUSrc), .y(aluB));
    alu  ALU (.A(aluA), .B(aluB), .ALUControl({1'b0, aluCtl}),   // Lab 6 ALU takes 4 bits
              .ALUResult(aluResult), .Zero(Zero), .LT(LT));

    // ---------------- memory-mapped I/O ----------------
    addressDecoderTop MEMSYS (
        .clk(clk), .rst(rst), .memWrite(MemWrite), .memRead(MemRead),
        .address(aluResult[9:0]), .writeData(readData2),
        .physical_sw(physical_sw), .readData(memReadData), .physical_leds(physical_leds)
    );

    // ---------------- write back ----------------
    assign LinkSel = Jump | Jalr;                                      // jal / jalr write PC + 4
    mux2 WBMUX   (.d0(aluResult), .d1(memReadData), .sel(MemtoReg), .y(wbData));
    mux2 LINKMUX (.d0(wbData), .d1(pcPlus4), .sel(LinkSel), .y(writeBack));
endmodule
