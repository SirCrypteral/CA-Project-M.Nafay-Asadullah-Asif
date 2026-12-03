`timescale 1ns / 1ps
// Lab 11 - Task 1: Program Counter
// Holds the current instruction address; updates on every positive clock edge.
module ProgramCounter(
    input             clk,
    input             reset,        // synchronous, active high: PC <- 0
    input      [31:0] pcNext,       // next PC chosen by mux2
    output reg [31:0] pc
);
    always @(posedge clk) begin
        if (reset)
            pc <= 32'd0;
        else
            pc <= pcNext;
    end
endmodule