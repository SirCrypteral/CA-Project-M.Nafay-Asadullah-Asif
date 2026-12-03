`timescale 1ns / 1ps

module DataMemory(
    input clk,
    input rst,          // Added asynchronous reset input
    input wren,
    input rden,
    input [8:0] address, // 512 x 32 storage
    input [31:0] writeData,
    output reg [31:0] readData
);
    reg [31:0] mem [0:511];
    integer i;

    // Synchronous Write with Asynchronous Reset
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            // Clear all memory locations on reset
            for (i = 0; i < 512; i = i + 1) begin
                mem[i] <= 32'b0;
            end
        end else if (wren) begin
            mem[address] <= writeData;
        end
    end

    // Combinational Read
    always @(*) begin
        readData = mem[address];
    end

endmodule