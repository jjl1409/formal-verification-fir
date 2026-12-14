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
     
    generate
        for (genvar k = 0; k < 64; k++) begin : g_fv_coefficient
            localparam [5:0] ADDR = 6'(k);

            a_stores_selected_coefficient:
                assert property (@(posedge clk) disable iff (!rst_n)
                    (cload && caddr == ADDR)
                    |=> (cmem_reg[k] == $past(cin)));

            a_preserves_unwritten_coefficient:
                assert property (@(posedge clk) disable iff (!rst_n)
                    (!cload || caddr != ADDR)
                    |=> $stable(cmem_reg[k]));
        end
    endgenerate

endmodule