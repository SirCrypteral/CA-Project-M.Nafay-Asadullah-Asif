// Stand-in for the Xilinx BUFG primitive so BoardTop.v can be compiled/linted with iverilog.
module BUFG(input I, output O); assign O = I; endmodule
