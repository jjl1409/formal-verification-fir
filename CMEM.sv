`timescale 1ns/1ps

module CMEM (out, clk, cen, wen, addr, data);
	output wire [15:0] out;
	input clk;
	input cen;
	input wen;
	input[5:0] addr;
	input[15:0] data;
	cmemory c_0 (.Q(out), 
		     .CLK(clk),
	 	     .CEN(cen), 
		     .WEN(wen), 
		     .A(addr), 
		     .D(data));
endmodule
