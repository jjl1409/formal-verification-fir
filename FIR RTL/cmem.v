module cmem (
    input clk,
    input rst_n,
    input cload,
    input [5:0] caddr,
    input signed [15:0] cin,
    input cmem_sel_en,
    input [5:0] c_sel,
    output reg signed [15:0] cmem_to_alu
);

    reg signed [15:0] cmem_reg [0:63];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i=0; i<64; i++) begin
                cmem_reg[i] <= 16'd0;
            end
        end
        else if (cload) cmem_reg[caddr] <= cin;
    end 

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) cmem_to_alu <= 16'd0;
        else begin
            if (cmem_sel_en) cmem_to_alu <= cmem_reg[c_sel];
            else cmem_to_alu <= 16'd0;
        end
    end
     
endmodule