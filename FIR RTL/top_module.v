module top_module (
    input clk,
    input rst_n,
    input cload,
    input signed [15:0] cin,
    input [5:0] caddr,
    input wr_valid,
    input signed [15:0] din,
    output wr_ready,
    output signed [15:0] dout,
    output wire valid_out
);

    wire rd_valid;
    wire rd_ready;
    wire [5:0] r_sel;
    wire reg_sel_en;
    wire [5:0] c_sel;
    wire cmem_sel_en;
    wire alu_en;
    wire signed [15:0] sh_reg;
    wire signed [15:0] cmem;
    wire signed [15:0] fifo_2shreg;

fsm u_fsm(.clk(clk), .rst_n(rst_n), .rd_valid(rd_valid), .cload(cload), .rd_ready(rd_ready), .r_sel(r_sel),
.reg_sel_en(reg_sel_en), .c_sel(c_sel), .cmem_sel_en(cmem_sel_en), .alu_en(alu_en), .valid_out(valid_out)
);

alu u_alu(.clk(clk), .rst_n(rst_n), .sh_reg(sh_reg), .cmem(cmem), .alu_en(alu_en), .done(valid_out), .dout(dout));

cmem u_cmem(.clk(clk), .rst_n(rst_n), .cload(cload), .caddr(caddr), .cin(cin), .cmem_sel_en(cmem_sel_en), .c_sel(c_sel),
.cmem_to_alu(cmem));

shift_reg u_shift_reg(.clk(clk), .rst_n(rst_n), .rd_valid(rd_valid), .rd_ready(rd_ready), .din(fifo_2shreg), .r_sel(r_sel),
.reg_sel_en(reg_sel_en), .reg_to_alu(sh_reg));

sync_fifo u_sync_fifo(.clk(clk), .rst_n(rst_n), .din(din), .wr_valid(wr_valid), .wr_ready(wr_ready), .rd_ready(rd_ready),
.rd_valid(rd_valid), .dout(fifo_2shreg));

endmodule
