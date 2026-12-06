module shift_reg(
    input clk,
    input rst_n,
    input rd_valid,
    input rd_ready,
    input signed [15:0] din,
    input [5:0] r_sel,
    input reg_sel_en,
    output reg signed [15:0] reg_to_alu
);
    reg signed [15:0] sh_reg [0:63];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (int i=0; i<64; i++) begin
                sh_reg[i] <= 16'd0;
            end
        end
        else begin
            if (rd_valid && rd_ready) begin
                sh_reg[0] <= din;

                for (int j=0; j<63; j++) begin
                    sh_reg[j+1] <= sh_reg[j];
                end 
            end
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) reg_to_alu <= 16'd0;
        else begin
            if (reg_sel_en) reg_to_alu <= sh_reg[r_sel];
            else reg_to_alu <= 16'd0;
        end
    end

endmodule