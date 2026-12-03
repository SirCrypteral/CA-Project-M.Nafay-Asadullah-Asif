`timescale 1ns / 1ps
// Lab 11 - Task 1: PC + 4 (next sequential instruction)
module pcAdder(
    input  [31:0] pc,
    output [31:0] pcPlus4
);
    assign pcPlus4 = pc + 32'd4;
endmodule