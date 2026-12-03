`timescale 1ns / 1ps
// Branch decision logic - NEW module for the course project (supports beq, bne, blt, bge).
//   funct3: 000 beq (Zero), 001 bne (~Zero), 100 blt (LT), 101 bge (~LT)
//   Zero and LT come from the ALU, which subtracts rs2 from rs1 for every branch.
module BranchControl(
    input        Branch,
    input  [2:0] funct3,
    input        Zero,
    input        LT,        // signed rs1 < rs2
    output       BranchTaken
);
    reg cond;
    always @(*) begin
        case (funct3)
            3'b000:  cond = Zero;     // beq
            3'b001:  cond = ~Zero;    // bne
            3'b100:  cond = LT;       // blt
            3'b101:  cond = ~LT;      // bge
            default: cond = 1'b0;
        endcase
    end
    assign BranchTaken = Branch & cond;
endmodule
