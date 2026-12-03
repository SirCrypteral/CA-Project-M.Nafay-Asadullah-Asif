`timescale 1ns / 1ps
// Lab 11 - Task 1: 2-to-1 mux. Used for the PC source: sel = PCSrc
//   sel = 0 -> d0 (PC + 4),  sel = 1 -> d1 (branch target)
module mux2 #(
    parameter WIDTH = 32
)(
    input  [WIDTH-1:0] d0,
    input  [WIDTH-1:0] d1,
    input              sel,
    output [WIDTH-1:0] y
);
    assign y = sel ? d1 : d0;
endmodule