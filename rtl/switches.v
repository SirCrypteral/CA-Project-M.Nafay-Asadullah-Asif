`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Muddassir Ali

// Module Name: switches
// Project Name: Counter
// Target Devices: Baasys 3
// 
//////////////////////////////////////////////////////////////////////////////////


module switches(
    input switchReadEnable,
    input [15:0] physical_sw,
    output reg [31:0] readData
);
    always @(*) begin
        if (switchReadEnable)
            readData = {16'd0, physical_sw};
        else
            readData = 32'd0;
    end
endmodule