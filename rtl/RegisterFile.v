`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/02/2026 10:23:02 AM
// Design Name: 
// Module Name: reg_file
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module RegisterFile(
    input clk,
    input rst,          // Added asynchronous reset input
    input WriteEnable,
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd,
    input [31:0] WriteData,
    output [31:0] ReadData1,
    output [31:0] ReadData2
);

    // 32 registers each 32 bits long
    reg [31:0] RF [31:0];

    // Initialize registers to 0 for a clean simulation waveform (keeping initial block for simulation)
    integer i;
    initial begin
        for (i = 0; i < 32; i = i + 1) begin
            RF[i] = 32'b0;
        end
    end

    // 32 to 1 MUXes for operand 1 and operand 2
    // Output of Reg 0 (x0) is hardwired to 0
    assign ReadData1 = (rs1 == 5'b0) ? 32'b0 : RF[rs1];
    assign ReadData2 = (rs2 == 5'b0) ? 32'b0 : RF[rs2];

    // 5 to 32 Write Decoder and Enable Logic with Asynchronous Reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Clear general purpose registers on reset (x0 remains hardwired via mux/logic)
            for (i = 0; i < 32; i = i + 1) begin
                RF[i] <= 32'b0;
            end
        end else if (WriteEnable && rd != 5'b0) begin
            // Write to x0 is ignored
            RF[rd] <= WriteData;
        end
    end

endmodule