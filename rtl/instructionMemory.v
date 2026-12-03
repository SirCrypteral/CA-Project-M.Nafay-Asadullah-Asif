`timescale 1ns / 1ps
// Instruction memory (Lab 10) - MODIFIED: enlarged from 256 B to 1 KB (256 instructions)
// so that the extended Task 2a program fits. Byte-addressable, little-endian.
module instructionMemory #(
    parameter OPERAND_LENGTH = 31,
    parameter MEM_FILE = "task1_fsm.mem"
)(
    input      [OPERAND_LENGTH:0] instAddress,   // PC
    output reg [31:0]             instruction
);
    reg [7:0] memory [0:1023];

    integer k;
    initial begin
        for (k = 0; k < 1024; k = k + 1) memory[k] = 8'h00;
        $readmemh(MEM_FILE, memory);
    end

    always @(*) begin
        instruction = { memory[instAddress[9:0] + 3],
                        memory[instAddress[9:0] + 2],
                        memory[instAddress[9:0] + 1],
                        memory[instAddress[9:0]    ] };
    end
endmodule
