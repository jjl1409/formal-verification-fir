module sync_fifo (
    input clk,
    input rst_n,
    input signed [15:0] din,
    input wr_valid,
    output wire wr_ready,
    input rd_ready,
    output wire rd_valid,
    output wire signed [15:0] dout
);

    reg signed [15:0] mem [0:7];
    reg [2:0] wr_ptr, rd_ptr;
    reg [3:0] count;
    wire push, pop;

    assign rd_valid = (count != 4'd0);
    assign pop = rd_valid && rd_ready;
    assign wr_ready = (count < 4'd8) || pop;
    assign push = wr_valid && wr_ready;

    // Present the current head before the read handshake.
    assign dout = rd_valid ? mem[rd_ptr] : 16'sd0;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 3'd0;
            rd_ptr <= 3'd0;
            count <= 4'd0;
        end
        else begin
            if (push) begin
                mem[wr_ptr] <= din;
                wr_ptr <= wr_ptr + 3'd1;
            end
            if (pop) rd_ptr <= rd_ptr + 3'd1;

            case ({push, pop})
                2'b10: count <= count + 4'd1;
                2'b01: count <= count - 4'd1;
                default: count <= count;
            endcase
        end
    end

endmodule
