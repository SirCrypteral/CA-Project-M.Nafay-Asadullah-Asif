`timescale 1ns / 1ps
// FPGA wrapper for the Basys 3 board.
//   100 MHz board clock -> divide by 100 -> 1 MHz processor clock (through a BUFG)
//   centre push button (pbin) -> synchroniser + debouncer -> processor reset
// Set this module as the top when programming the board.
module BoardTop #(
    parameter MEM_FILE      = "task1_fsm.mem",   // Task 1; "task2_arith.mem" for Tasks 2a/2b
    parameter DEBOUNCE_BITS = 19                 // 2^19 cycles of 100 MHz = ~5 ms
)(
    input         clk,            // 100 MHz oscillator (W5)
    input         pbin,           // centre button btnC (U18) = reset
    input  [15:0] physical_sw,    // switches
    output [15:0] physical_leds   // LEDs
);
    // ---------------- 100 MHz -> 1 MHz ----------------
    reg [5:0] div_cnt = 6'd0;
    reg       clk_div = 1'b0;
    always @(posedge clk) begin
        if (div_cnt == 6'd49) begin
            div_cnt <= 6'd0;
            clk_div <= ~clk_div;          // toggles every 50 cycles -> 100 / 100 = 1 MHz
        end else
            div_cnt <= div_cnt + 6'd1;
    end

    wire cpu_clk;
    BUFG cpu_clk_buf (.I(clk_div), .O(cpu_clk));

    // ---------------- reset button: synchronise + debounce (100 MHz domain) ----------------
    reg [1:0] btn_sync = 2'b00;
    always @(posedge clk) btn_sync <= {btn_sync[0], pbin};

    reg [DEBOUNCE_BITS-1:0] db_cnt = 0;
    reg                     rst_db = 1'b0;
    always @(posedge clk) begin
        if (btn_sync[1] == rst_db)
            db_cnt <= 0;
        else begin
            db_cnt <= db_cnt + 1'b1;
            if (&db_cnt) rst_db <= btn_sync[1];
        end
    end

    // ---------------- reset into the 1 MHz domain (also resets at power-up) ----------------
    reg [1:0] rst_sync = 2'b11;
    always @(posedge cpu_clk) rst_sync <= {rst_sync[0], rst_db};
    wire rst = rst_sync[1];

    TopLevelProcessor #(.MEM_FILE(MEM_FILE)) cpu (
        .clk(cpu_clk), .rst(rst),
        .physical_sw(physical_sw), .physical_leds(physical_leds)
    );
endmodule
