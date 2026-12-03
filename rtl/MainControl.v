`timescale 1ns / 1ps
// Main control unit - Lab 9 (LAB09-Git-Asadullah-Muhammad-Nafay/MAIN_CONTROL.v), MODIFIED for the course project:
//   NEW opcode lui  (0110111): RegWrite, ALUSrc, ALUOp 00 (add) and the NEW output Lui (ALU input A forced to 0)
//   NEW opcode jal  (1101111): RegWrite and the NEW output Jump   (supporting instruction, not counted)
//   NEW opcode jalr (1100111): RegWrite, ALUSrc and the NEW output Jalr (supporting instruction, not counted)
//   ori needs no change here: the I-type case already sets ALUOp = 11.
module MainControl (
    input  wire [6:0] opcode,
    output reg        RegWrite,
    output reg        ALUSrc,
    output reg        MemRead,
    output reg        MemWrite,
    output reg        MemtoReg,
    output reg        Branch,
    output reg  [1:0] ALUOp,
    output reg        Jump,      // NEW: jal  -> PC = PC + imm, rd = PC + 4
    output reg        Jalr,      // NEW: jalr -> PC = (rs1 + imm) & ~1, rd = PC + 4
    output reg        Lui        // NEW: lui  -> ALU input A = 0, result = imm
);
    always @(*) begin
        // Safe defaults (also cover the X entries and unknown opcodes)
        RegWrite = 1'b0;
        ALUSrc   = 1'b0;
        MemRead  = 1'b0;
        MemWrite = 1'b0;
        MemtoReg = 1'b0;
        Branch   = 1'b0;
        ALUOp    = 2'b00;
        Jump     = 1'b0;
        Jalr     = 1'b0;
        Lui      = 1'b0;

        case (opcode)
            7'b0110011: begin // R-type
                RegWrite = 1'b1;
                ALUOp    = 2'b10;
            end
            7'b0010011: begin // ADDI, ORI (I-type ALU)
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
                ALUOp    = 2'b11;
            end
            7'b0000011: begin // LW, LH, LB
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
                MemRead  = 1'b1;
                MemtoReg = 1'b1;
                ALUOp    = 2'b00;
            end
            7'b0100011: begin // SW, SH, SB (MemtoReg = X -> 0)
                ALUSrc   = 1'b1;
                MemWrite = 1'b1;
                ALUOp    = 2'b00;
            end
            7'b1100011: begin // BEQ, BNE, BLT, BGE (MemtoReg = X -> 0); BranchControl picks the condition
                Branch   = 1'b1;
                ALUOp    = 2'b01;
            end
            7'b0110111: begin // LUI                                              [NEW]
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
                ALUOp    = 2'b00;
                Lui      = 1'b1;
            end
            7'b1101111: begin // JAL                                              [NEW, supporting]
                RegWrite = 1'b1;
                Jump     = 1'b1;
            end
            7'b1100111: begin // JALR                                             [NEW, supporting]
                RegWrite = 1'b1;
                ALUSrc   = 1'b1;
                Jalr     = 1'b1;
            end
            default: ; // keep safe defaults
        endcase
    end
endmodule
