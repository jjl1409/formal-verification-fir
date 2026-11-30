`timescale 1ns/1ps

// Basic adder function (same as from pre-project lab assignments)
// Adds two 32-bit inputs, producing 32-bit output (overflow is not necessary
module adder32 (clk, resetn, input1, input2, output1);
    input clk, resetn;
    input [31:0] input1;
    input [31:0] input2;
    output [31:0] output1;

	wire [32:0] carry;
	assign carry[0] = 0;
	genvar k;
	generate
    	for (k = 0; k < 32; k = k + 1) begin
    		assign output1[k] = input1[k]^input2[k]^carry[k];
    		assign carry[k+1] = (input1[k]&input2[k])|(carry[k]&(input1[k]^input2[k]));
    	end
    endgenerate
endmodule

// Multiplier module for two 15 bit inputs, producing 32-bit output
module multiplier (clk, resetn, a, b, c);
    input clk, resetn;
    input [15:0] a;
    input [15:0] b;
    output [31:0] c;
	
    wire [31:0] product [15:0];
    wire [31:0] sum [14:0];
    wire [15:0] a_temp;
    wire [15:0] b_temp;
	// Converts to unsigned (negates number if negative)
    assign a_temp = a[15] ? (~a + 1) : a;
	assign b_temp = b[15] ? (~b + 1) : b;
    genvar k;
    // Creates partial products of a * b[k]; 0 if b[k] is 0 else is a
	// Also left shifts by k to represent place value
	generate
    	for (k = 0; k < 16; k = k + 1) begin
            assign product[k] = b_temp[k] ? a_temp << k: 0;
    	end
    endgenerate
        // Adding in sets of two; adds 8 sets of two, then 4 sets of two, then two sets of two,
    // then one set of two. This results in 4 adder delays vs. all 16.
    generate
        for (k = 0; k < 8; k = k + 1) begin
            adder32 a_0 (clk, resetn, product[k], product[k+8], sum[k]);
    	end
    endgenerate
    generate
        for (k = 0; k < 4; k = k + 1) begin
            adder32 a_1 (clk, resetn, sum[k], sum[k+4], sum[k+8]);
    	end
    endgenerate
    generate
        for (k = 0; k < 2; k = k + 1) begin
            adder32 a_2 (clk, resetn, sum[k+8], sum[k+10], sum[k + 12]);
    	end
    endgenerate
    adder32 a_3 (clk, resetn, sum[12], sum[13], sum[14]);
    // Converts back to signed
    assign c = (a[15] ^ b[15]) ? ~sum[14] + 1 : sum[14]; 
endmodule


