`timescale 1ns / 1ps
// Lab 11 - Task 1: Branch target = PC + (sign-extended immediate << 1)
// immGen outputs the B-type offset WITHOUT its implicit zero bit (imm[12:1]),
// so the shift left by 1 here restores the byte offset (matches the datapath figure).
module branchAdder(
    input  [31:0] pc,
    input  [31:0] imm,
    output [31:0] branchTarget
);
    assign branchTarget = pc + (imm << 1);
endmodule