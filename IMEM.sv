`timescale 1ns/1ps

module IMEM (out, clk, cen, wen, addr, data);
	function[8:0] demul;
		input [2:0] addr;
		input en;
		begin
			if (en)
				demul = 8'b11111111;
			else
				case(addr)
					0: demul = 8'b11111110;
					1: demul = 8'b11111101;
					2: demul = 8'b11111011;
					3: demul = 8'b11110111;
					4: demul = 8'b11101111;
					5: demul = 8'b11011111;
					6: demul = 8'b10111111;
					7: demul = 8'b01111111;
				endcase
		end
	endfunction
	
	output wire [15:0] out;
	input clk;
	input cen;
	input wen;
	input[13:0] addr;
	input[15:0] data;
	wire[7:0] temp_cen;
	wire[7:0] temp_wen;
	wire[15:0] temp_out [7:0];
	wire[2:0] demul_addr;
	
	assign demul_addr = addr[13:11];
	assign temp_cen = demul(demul_addr, cen);
	assign temp_wen = demul(demul_addr, wen);
	
	genvar i;
	// Generating eight instances of 32kb ram (256 words * 8 * 16 bits)
	generate
		for (i=0; i < 8; i = i + 1)
			begin
			mem32k mem32k_0(
				.out(temp_out[i]),
				.clk(clk), 
				.cen(temp_cen[i]), 
				.wen(temp_wen[i]), 
				.addr(addr[10:0]), 
				.data(data));
			end
	endgenerate
	// Ternary conditional for output based on demul_addr
	assign out = demul_addr[2] ? (demul_addr[1] ? (demul_addr[0] ? temp_out[7] : temp_out[6]):
												  (demul_addr[0] ? temp_out[5] : temp_out[4])):
								 (demul_addr[1] ? (demul_addr[0] ? temp_out[3] : temp_out[2]):
												  (demul_addr[0] ? temp_out[1] : temp_out[0]));			  
endmodule	

module mem32k (out, clk, cen, wen, addr, data);
	// Small demul function to use one-hot encoding for temp_cen and temp_wen; note inversion of  
	// bits
	function[8:0] demul;
		input [2:0] addr;
		input en;
		begin
			if (en)
				demul = 8'b11111111;
			else
				case(addr)
					0: demul = 8'b11111110;
					1: demul = 8'b11111101;
					2: demul = 8'b11111011;
					3: demul = 8'b11110111;
					4: demul = 8'b11101111;
					5: demul = 8'b11011111;
					6: demul = 8'b10111111;
					7: demul = 8'b01111111;
				endcase
		end
	endfunction

	output wire [15:0] out;
	input clk;
	input cen;
	input wen;
	input[10:0] addr;
	input[15:0] data;
	wire[7:0] temp_cen;
	wire[7:0] temp_wen;
	wire[15:0] temp_out [7:0];
	wire[2:0] demul_addr;
	
	assign demul_addr = addr[10:8];
	assign temp_cen = demul(demul_addr, cen);
	assign temp_wen = demul(demul_addr, wen);
	
	genvar i;
	// Generating eight instances of 4kb ram (256 words * 16 bits)
	generate
		for (i=0; i < 8; i = i + 1)
			begin
			memory memory_0(
				.Q(temp_out[i]),
				.CLK(clk), 
				.CEN(temp_cen[i]), 
				.WEN(temp_wen[i]), 
				.A(addr[7:0]), 
				.D(data));
			end
	endgenerate
	// Ternary conditional for output based on demul_addr
	assign out = demul_addr[2] ? (demul_addr[1] ? (demul_addr[0] ? temp_out[7] : temp_out[6]):
												  (demul_addr[0] ? temp_out[5] : temp_out[4])):
								 (demul_addr[1] ? (demul_addr[0] ? temp_out[3] : temp_out[2]):
												  (demul_addr[0] ? temp_out[1] : temp_out[0]));			  

endmodule
