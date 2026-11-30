`timescale 1ns/1ps

// module register(clk, en, din, dout);
//     input clk, en;
//     input [32:0] din;
//     output [32:0] dout;
//     reg [32:0] data;

//     assign dout = data;
//     always @(negedge clk)
//     begin
//         if (en) data = 0;
//         else data = din;
//     end
// endmodule

module FIR (clk, resetn, din, addr, iload, cload, dout, valid, imem_o, cmem_o, imem_addr_o, cmem_addr_o, m_o, a_a, a_b, a_o, i_o);
    input clk, resetn, iload, cload;
    input [15:0] din;
    input [13:0] addr;
    output wire [31:0] dout;
    output valid;
    parameter[2:0]
    S0 = 3'h0,
    S1 = 3'h1,
    S2 = 3'h2,
    S3 = 3'h3,
    S4 = 3'h4,
    S5 = 3'h5,
    S6 = 3'h6,
    S7 = 3'h7;

    reg [2:0] state;
    reg[2:0] state_next;

    // Valid output
    assign valid = (state == S6 && state_next == S3);



    // Various registers
    reg[13:0] imem_addr;

    reg [5:0] cmem_addr;
    reg imem_neg;
    reg [13:0] i;

    // Debugging wires
    output[15:0] imem_o;
    output[15:0] cmem_o;
    output[31:0] m_o;
    output[31:0] a_a;
    output[31:0] a_o;
    assign a_a = imem_neg ? 0 : m_o;
    output wire [31:0] a_b;
    // assign dout = {imem_o, cmem_o};

    // More registers
    output wire [13:0] i_o;
    output [13:0] imem_addr_o;
    output [5:0] cmem_addr_o;
    assign i_o = i;
    assign cmem_addr_o = cmem_addr;
    assign imem_addr_o = imem_addr;

    reg [31:0]total;
    reg [31:0] a_2;
    assign a_b = a_2;
    assign dout = total;

    // Instantiation of modules
    IMEM i0 (
             .out(imem_o),
             .clk(clk), 
             .cen(1'b0), 
             .wen(~iload), 
             .addr(imem_addr_o), 
            //  .addr(addr), 
             .data(din));
    CMEM c0 (
             .out(cmem_o),
             .clk(clk), 
             .cen(1'b0), 
             .wen(~cload), 
             .addr(cmem_addr_o), 
            //  .addr(addr[5:0]), 
             .data(din));
    multiplier m0 (
    	.clk(clk), 
    	.resetn(resetn), 
    	.a(cmem_o), 
    	.b(imem_o), 
    	.c(m_o));
    adder32 a0 (
        .clk(clk), 
        .resetn(resetn), 
        .input1(a_a), 
        .input2(a_b), 
        .output1(a_o));

    // State table flip flop, along with asynchronous reset
    always @(posedge clk, posedge resetn) begin
        if (resetn) begin 
            state <= S0;
        end
        else state <= state_next;
    end

    // Transition table + flip flops
    always @(negedge clk) begin
        state_next = state;
        case (state)
        // Start stage
            S0:
                if (iload) begin
                    i = addr;
                    a_2 = addr;
                    total = addr;
                    state_next = S1;
                    imem_addr = addr;
                end
                else state_next = S0;
        // Loading inputs into imem
            S1:
                if (!iload && cload) begin
                    state_next = S2;
                    cmem_addr = addr;
                    imem_addr = 0;
                end
                else begin
                    state_next = S1;
                    imem_addr = addr;
                    cmem_addr = 0;
                end
        // Loading inputs into cmem
            S2: begin
                if (!cload) begin 
                    state_next = S3;
                end
                else begin 
                    state_next = S2;
                    cmem_addr = addr;
                end
                total = 0;
            end
        // Checks if i is done; if not, continues to next stage, setting registers, 
            S3: 
            begin
                if (i_o == 10000) begin 
                    state_next = S7;
                    imem_addr = i_o;
                    cmem_addr = 6'b0;
                    // imem_neg = 1;
                end
                else begin 
                    state_next = S4;
                    imem_neg = 1'b0;
                    imem_addr = i_o;
                    cmem_addr = 6'b0;
                end
                total = 0;
                // i = i + 1;
             end
             
        // Mostly empty stage to process result of multiplier + adder
            S4: begin 
            	// if (cmem_addr > 0) total = a_o;
                a_2 = total;
                state_next = S5;
            end
        // Increments imem_addr and decrements cmem_addr if possible
        // Either returns to S4 to begin multiplier+adder loop again or goes to S6 when
        // cmem is done
            S5: begin
                if (cmem_addr >= 63) state_next = S6;
            	else begin
                    cmem_addr = cmem_addr_o + 1;
                    if (imem_addr == 0) begin
                        imem_neg = 1;
                        // imem_addr = imem_addr_o;
                    end
            	    else begin 
                        imem_addr = imem_addr_o - 1;
                        // imem_neg = 0;
                    end
                    state_next = S4;
                end
                total = a_o;
            end 
        // Triggers output; increments i as well
            S6: begin
                // total = a_o;
            	i = i_o + 1;
            	state_next = S3;
            end
        // Default cases + finished state;
            S7: state_next = S7;
            default: state_next = state_next;
        endcase
    end
endmodule
