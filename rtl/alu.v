`timescale 1ns / 1ps
// 32-bit ALU - Lab 6 (Lab06-Git-Muhammad-Nafay-Asadullah/ALU_top.v), MODIFIED for the course project:
//   NEW output LT = signed (A < B), used by BranchControl for blt / bge.
//   It reuses the subtraction the ALU already does for branches: the 33-bit difference {0,A} - {0,B}
//   has bit 32 = 1 exactly when A < B unsigned (borrow out).
//     same sign bits      -> signed A < B  <=>  unsigned A < B  <=>  borrow
//     different sign bits -> signed A < B  <=>  A is negative   <=>  A[31]
module alu (
    input       [31:0] A,
    input       [31:0] B,
    input       [3:0]  ALUControl,
    output reg  [31:0] ALUResult,
    output             Zero,
    output             LT                                  // NEW
);

    // Set Zero flag: High if all bits of ALUResult are 0
    assign Zero = (ALUResult == 32'b0);

    // NEW: signed less-than from the borrow of A - B
    wire [32:0] diff = {1'b0, A} - {1'b0, B};
    assign LT = (A[31] ^ B[31]) ? A[31] : diff[32];

    // Implementation according to the block diagram:
    always @(*) begin
        case (ALUControl)
            4'b0000: ALUResult = A & B;                   // AND
            4'b0001: ALUResult = A | B;                   // OR
            4'b0010: ALUResult = A + B;                   // ADD
            4'b0011: ALUResult = A ^ B;                   // XOR
            4'b0100: ALUResult = A << B[4:0];             // SLL 
            4'b0101: ALUResult = A >> B[4:0];             // SRL 
            4'b0110: ALUResult = A - B;                   // SUB
            default: ALUResult = 32'b0;                   // Default case
        endcase 
    end
endmodule
