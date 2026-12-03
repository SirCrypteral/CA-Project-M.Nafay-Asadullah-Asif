`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Muddassir Ali

// Module Name: leds
// Project Name: Counter
// Target Devices: Baasys 3
// 
//////////////////////////////////////////////////////////////////////////////////
module leds(
    input clk,
    input rst,
    input [31:0] writeData,
    input ledWrite,
    output reg [15:0] physical_leds
);
    always @(posedge clk or posedge rst) begin
        if (rst)
            physical_leds <= 16'd0;
        else if (ledWrite)
            physical_leds <= writeData[15:0];
    end
endmodule