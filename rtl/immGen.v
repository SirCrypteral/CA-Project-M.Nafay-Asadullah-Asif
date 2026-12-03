`timescale 1ns / 1ps
// Immediate generator (Lab 11) - MODIFIED for the course project.
//   I-type (ALU-imm, loads, jalr): imm[11:0]  = inst[31:20]
//   S-type (stores):               imm[11:0]  = {inst[31:25], inst[11:7]}
//   B-type (branches):             imm[12:1]  = {inst[31], inst[7], inst[30:25], inst[11:8]}
//   J-type (jal)            [NEW]: imm[20:1]  = {inst[31], inst[19:12], inst[20], inst[30:21]}
//   U-type (lui)            [NEW]: imm[31:12] = inst[31:12], low 12 bits = 0
// B- and J-type outputs are imm[12:1] / imm[20:1] sign-extended (bit 0 is always 0 and is
// NOT included); branchAdder shifts them left by 1 to get the byte offset.
module immGen(
    input      [31:0] instruction,
    output reg [31:0] imm
);
    wire [6:0] opcode = instruction[6:0];

    always @(*) begin
        case (opcode)
            7'b0010011,                 // I-type ALU (addi, ori)
            7'b0000011,                 // I-type load (lw)
            7'b1100111:                 // I-type jalr
                imm = {{20{instruction[31]}}, instruction[31:20]};

            7'b0100011:                 // S-type (sw)
                imm = {{20{instruction[31]}}, instruction[31:25], instruction[11:7]};

            7'b1100011:                 // B-type (beq, bne, blt, bge)
                imm = {{20{instruction[31]}}, instruction[31], instruction[7],
                       instruction[30:25], instruction[11:8]};

            7'b1101111:                 // J-type (jal)                      [NEW]
                imm = {{12{instruction[31]}}, instruction[31], instruction[19:12],
                       instruction[20], instruction[30:21]};

            7'b0110111:                 // U-type (lui)                      [NEW]
                imm = {instruction[31:12], 12'b0};

            default:
                imm = 32'd0;
        endcase
    end
endmodule
