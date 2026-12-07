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

    a_fifo_to_shift_reg:
        assert property (@(posedge clk) disable iff (!rst_n)
            (rd_valid && rd_ready)
            |=> (u_shift_reg.sh_reg[0] == $past(fifo_2shreg)));

    c_nonzero_fifo_read:
        cover property (@(posedge clk) disable iff (!rst_n)
            rd_valid && rd_ready && (fifo_2shreg != 16'sd0));

        a_mac_runs_64_cycles:
        assert property (@(posedge clk) disable iff (!rst_n)
            (rd_valid && rd_ready)
            |=> (!alu_en) ##1 (alu_en)[*64] ##1 (!alu_en));

    a_output_valid_timing:
        assert property (@(posedge clk) disable iff (!rst_n)
            (rd_valid && rd_ready)
            |=> (!valid_out)[*65] ##1 valid_out ##1 (!valid_out));

    generate
        for (genvar k = 0; k < 64; k++) begin : g_tap_sequence
            localparam [5:0] TAP = k;
            localparam integer TAP_DELAY = k + 1;

            a_tap_sequence:
                assert property (@(posedge clk) disable iff (!rst_n)
                    (rd_valid && rd_ready) |->
                    ##TAP_DELAY
                    (reg_sel_en && cmem_sel_en &&
                     (r_sel == TAP) && (c_sel == TAP)));
        end
    endgenerate

    a_mac_operands_match_selected_tap:
        assert property (@(posedge clk) disable iff (!rst_n)
            (reg_sel_en && cmem_sel_en)
            |=> (alu_en &&
                 sh_reg == $past(u_shift_reg.sh_reg[r_sel]) &&
                 cmem   == $past(u_cmem.cmem_reg[c_sel])));

`ifdef FIR_FORMAL_END_TO_END
    reg fv_load_seen, fv_configured;
    reg signed [15:0] fv_pending [0:7];
    reg [3:0] fv_pending_count;
    reg signed [15:0] fv_samples [0:63];
    reg signed [15:0] fv_coefficients [0:63];
    reg [6:0] fv_cycles_left;
    reg signed [37:0] fv_sum;
    reg fv_valid_out;

    wire fv_accept = wr_valid && wr_ready;
    wire fv_start = fv_configured && (fv_cycles_left == 7'd0) &&
                    (fv_pending_count != 4'd0);
    wire [2:0] fv_tail = fv_pending_count[2:0] - {2'b00, fv_start};

    wire [5:0] fv_tap = 6'(7'd64 - fv_cycles_left);
    wire signed [31:0] fv_product = fv_samples[fv_tap] * fv_coefficients[fv_tap];
    wire signed [37:0] fv_product_ext = {{6{fv_product[31]}}, fv_product};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            fv_load_seen <= 1'b0;
            fv_configured <= 1'b0;
            fv_pending_count <= 4'd0;
            fv_cycles_left <= 7'd0;
            fv_sum <= 38'sd0;
            fv_valid_out <= 1'b0;
            for (int k = 0; k < 64; k++) begin
                fv_samples[k] <= 16'sd0;
                fv_coefficients[k] <= 16'sd0;
            end
        end
        else begin
            if (cload) begin
                fv_load_seen <= 1'b1;
                fv_coefficients[caddr] <= cin;
            end
            if (fv_load_seen && !cload)
                fv_configured <= 1'b1;

            if (fv_start) begin
                for (int k = 0; k < 7; k++)
                    fv_pending[k] <= fv_pending[k + 1];

                fv_samples[0] <= fv_pending[0];
                for (int k = 1; k < 64; k++)
                    fv_samples[k] <= fv_samples[k - 1];
            end
            if (fv_accept)
                fv_pending[fv_tail] <= din;

            case ({fv_accept, fv_start})
                2'b10: fv_pending_count <= fv_pending_count + 4'd1;
                2'b01: fv_pending_count <= fv_pending_count - 4'd1;
                default: fv_pending_count <= fv_pending_count;
            endcase

            fv_valid_out <= (fv_cycles_left == 7'd1);
            if (fv_start) begin
                fv_cycles_left <= 7'd65;
                fv_sum <= 38'sd0;
            end
            else if (fv_cycles_left != 7'd0) begin
                fv_cycles_left <= fv_cycles_left - 7'd1;
                if (fv_cycles_left <= 7'd64)
                    fv_sum <= fv_sum + fv_product_ext;
            end
        end
    end

    as_coefficients_fixed:
        assume property (@(posedge clk) disable iff (!rst_n)
            fv_configured |-> !cload);

    a_fir_input_ready:
        assert property (@(posedge clk) disable iff (!rst_n)
            (fv_pending_count <= 4'd8) &&
            (wr_ready == ((fv_pending_count < 4'd8) || fv_start)));

    a_fir_output_schedule:
        assert property (@(posedge clk) disable iff (!rst_n)
            valid_out == fv_valid_out);

    a_fir_dispatch_matches:
        assert property (@(posedge clk) disable iff (!rst_n)
            fv_start == (rd_valid && rd_ready));

    generate
        for (genvar b = 0; b < 16; b++) begin : g_fir_ref_state
            wire [7:0] pending_match;
            wire [63:0] history_match;
            wire [63:0] coeff_match;

            for (genvar k = 0; k < 8; k++) begin : g_pending
                localparam [2:0] SLOT = 3'(k);
                wire [2:0] addr = u_sync_fifo.rd_ptr + SLOT;

                assign pending_match[k] =
                    (fv_pending_count <= {1'b0, SLOT}) ||
                    (fv_pending[k][b] == u_sync_fifo.mem[addr][b]);
            end

            for (genvar k = 0; k < 64; k++) begin : g_tap
                assign history_match[k] =
                    (fv_samples[k][b] == u_shift_reg.sh_reg[k][b]);
                assign coeff_match[k] =
                    (fv_coefficients[k][b] == u_cmem.cmem_reg[k][b]);
            end

            a_reference_state_matches:
                assert property (@(posedge clk) disable iff (!rst_n)
                    (fv_start == (rd_valid && rd_ready)) &&
                    (fv_pending_count <= 4'd8) &&
                    (fv_pending_count == u_sync_fifo.count) &&
                    (u_sync_fifo.wr_ptr ==
                        (u_sync_fifo.rd_ptr + fv_pending_count[2:0])) &&
                    (&pending_match) && (&history_match) && (&coeff_match));
        end
    endgenerate

    a_fir_reference_operands:
        assert property (@(posedge clk) disable iff (!rst_n)
            (fv_cycles_left >= 7'd1 && fv_cycles_left <= 7'd64)
            |-> (alu_en &&
                 sh_reg == fv_samples[fv_tap] &&
                 cmem   == fv_coefficients[fv_tap]));

        wire fv_mac_active =
        (fv_cycles_left >= 7'd1) && (fv_cycles_left <= 7'd64);

    a_fir_sums_start_at_zero:
        assert property (@(posedge clk) disable iff (!rst_n)
            fv_start |-> ##2
            (fv_cycles_left == 7'd64 &&
             u_alu.mac == 38'sd0 && fv_sum == 38'sd0));

    a_fir_sums_stay_equal:
        assert property (@(posedge clk) disable iff (!rst_n)
            (fv_mac_active && alu_en &&
             u_alu.mac == fv_sum &&
             u_alu.fv_product_ext == fv_product_ext)
            |=> (u_alu.mac == fv_sum));

    a_fir_reference_mac_window:
        assert property (@(posedge clk) disable iff (!rst_n)
            fv_start |-> ##2 (fv_mac_active && alu_en)[*64]
                            ##1 fv_valid_out);

    a_fir_accumulators_match:
        assert property (@(posedge clk) disable iff (!rst_n)
            (fv_mac_active || fv_valid_out)
            |-> (u_alu.mac == fv_sum));

    a_fir_output_value:
        assert property (@(posedge clk) disable iff (!rst_n)
            fv_valid_out |-> (dout == fv_sum[36:21]));

    c_fir_nonzero_output:
        cover property (@(posedge clk) disable iff (!rst_n)
            valid_out && (dout != 16'sd0));
`endif

endmodule
