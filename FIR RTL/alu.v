module alu (
    input clk,
    input rst_n,
    input signed [15:0] sh_reg,
    input signed [15:0] cmem,
    input alu_en,
    input done,
    output signed [15:0] dout
);

    reg signed [31:0] reg_x_cmem;
    reg signed [37:0] mac, next_mac;

    // 因為是 floating to fixed point 一連串動作，所以打算用 procedural method 將所有步驟用 begin... end 一次打包。
    always @* begin
        if (alu_en) begin
            reg_x_cmem = sh_reg * cmem;
            next_mac = mac + {{6{reg_x_cmem[31]}}, reg_x_cmem};
        end
        else begin
            next_mac = 38'd0;
            reg_x_cmem = 32'd0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) mac <= 38'd0;
        else begin
            if (alu_en) mac <= next_mac;
            else mac <= 38'd0;
        end
    end

    assign dout = {16{done}} & mac[36:21];
    
endmodule