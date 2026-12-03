`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10/09/2026 09:31:17 AM
// Design Name: 
// Module Name: AddressDecoder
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


module AddressDecoder(
    input [9:8] address_high,
    input memWrite,
    input memRead,
    output reg dataMemWrite,
    output reg dataMemRead,
    output reg ledWrite,
    output reg switchReadEnable
);
    always @(*) begin
        // Default states
        dataMemWrite     = 1'b0;
        dataMemRead      = 1'b0;
        ledWrite         = 1'b0;
        switchReadEnable = 1'b0;

        case (address_high)
            2'b00, 2'b01: begin // Data Memory (512 locations)
                dataMemWrite = memWrite;
                dataMemRead  = memRead;
            end
            2'b10: begin // LED Module
                ledWrite = memWrite;
            end
            2'b11: begin // Switch Module
                switchReadEnable = memRead;
            end
            default: ;
        endcase
    end
endmodule