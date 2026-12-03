module addressDecoderTop(
    input clk,
    input rst,
    input memWrite,
    input memRead,
    input [9:0] address, // [9:8] for decoder, [7:0] for memory
    input [31:0] writeData,
    input [15:0] physical_sw,
    output [31:0] readData,
    output [15:0] physical_leds
);
    wire dMemWrite, dMemRead, lWrite, sReadEn;
    wire [31:0] dMemReadData, switchReadData;

    // Address Decoder Block
    AddressDecoder decoder (
        .address_high(address[9:8]),
        .memWrite(memWrite),
        .memRead(memRead),
        .dataMemWrite(dMemWrite),
        .dataMemRead(dMemRead),
        .ledWrite(lWrite),
        .switchReadEnable(sReadEn)
    );

    // Data Memory Block (512x32)
    DataMemory dmem (
        .clk(clk),
        .wren(dMemWrite),
        .rden(dMemRead),
        .address(address[8:0]),
        .writeData(writeData),
        .readData(dMemReadData)
    );

    // LED Module Block
    leds led_mod (
        .clk(clk),
        .rst(rst),
        .writeData(writeData),
        .ledWrite(lWrite),
        .physical_leds(physical_leds)
    );

    // Switch Module Block
    switches switch_mod (
        .switchReadEnable(sReadEn),
        .physical_sw(physical_sw),
        .readData(switchReadData)
    );

    // Read Data Mux Block (Selects between Memory and Switches)
    assign readData = (sReadEn) ? switchReadData : dMemReadData;

endmodule