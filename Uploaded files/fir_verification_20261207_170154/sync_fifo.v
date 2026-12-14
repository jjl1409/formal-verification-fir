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

    a_count_in_range:
        assert property (@(posedge clk) disable iff (!rst_n)
            count <= 4'd8);

    c_fifo_full:
        cover property (@(posedge clk) disable iff (!rst_n)
            count == 4'd8);

    reg signed [15:0] ref_queue [0:7];
    reg [3:0] ref_count;
    wire ref_valid = (ref_count != 4'd0);
    wire ref_pop   = ref_valid && rd_ready;
    wire ref_ready = (ref_count < 4'd8) || ref_pop;
    wire ref_push  = wr_valid && ref_ready;

    // A simultaneous read frees one slot before appending the new data.
    wire [2:0] ref_tail = ref_count[2:0] - {2'b00, ref_pop};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ref_count <= 4'd0;
        end else begin
            if (ref_pop) begin
                for (int i = 0; i < 7; i++)
                    ref_queue[i] <= ref_queue[i + 1];
            end

            if (ref_push)
                ref_queue[ref_tail] <= din;

            case ({ref_push, ref_pop})
                2'b10: ref_count <= ref_count + 4'd1;
                2'b01: ref_count <= ref_count - 4'd1;
                default: ref_count <= ref_count;
            endcase
        end
    end

    a_fifo_handshake:
        assert property (@(posedge clk) disable iff (!rst_n)
            rd_valid == ref_valid && wr_ready == ref_ready);

    generate
        for (genvar b = 0; b < 16; b++) begin : g_data_order
            wire [7:0] slot_matches;

            for (genvar k = 0; k < 8; k++) begin : g_slot
                localparam [3:0] SLOT = k;
                wire [2:0] addr = rd_ptr + SLOT[2:0];

                assign slot_matches[k] =
                    (ref_count <= SLOT) ||
                    (mem[addr][b] == ref_queue[k][b]);
            end

            a_bit_order:
                assert property (@(posedge clk) disable iff (!rst_n)
                    (count <= 4'd8) &&
                    (count == ref_count) &&
                    (wr_ptr == (rd_ptr + count[2:0])) &&
                    (&slot_matches) &&
                    (!ref_pop || (dout[b] == ref_queue[0][b])));
        end
    endgenerate

    c_full_read_write:
        cover property (@(posedge clk) disable iff (!rst_n)
            (ref_count == 4'd8) && ref_push && ref_pop);

endmodule
