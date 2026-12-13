module fsm (
    input clk,
    input rst_n,
    input rd_valid,
    input cload,
    output wire rd_ready,
    output wire [5:0] r_sel,
    output wire reg_sel_en,
    output wire [5:0] c_sel,
    output wire cmem_sel_en,
    output reg alu_en,
    output reg valid_out
);

    parameter STB=0, Load_c=1, Wait_in=2, Operation=3, DONE=4;

    reg [2:0] state, next_state;
    reg [5:0] cnt;

    wire valid_out_d, alu_en_d;

    always @* begin
        next_state = state;

        case(state)
            STB: begin
                if (cload) next_state = Load_c;
                else next_state = STB;
            end
            Load_c: begin
                if (cload) next_state = Load_c;
                else next_state = Wait_in;
            end
            Wait_in: begin
                if (rd_valid && rd_ready) next_state = Operation;
                else next_state = Wait_in;
            end
            Operation: begin
                if (cnt==63) next_state = DONE;
                else next_state = Operation;
            end
            DONE: begin
                next_state = Wait_in;
            end
            default: next_state = STB;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) state <= STB;
        else state <= next_state;
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) cnt <= 6'd0;
        else begin
            if (state == Operation) cnt <= cnt + 6'd1;
            else cnt <= 6'd0;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_out <= 1'd0;
            alu_en <= 1'd0;
        end
        else begin
            valid_out <= valid_out_d;
            alu_en <= alu_en_d;
        end
    end
    
    assign r_sel = cnt;
    assign c_sel = cnt;
    assign rd_ready = (state == Wait_in);
    assign reg_sel_en = (state == Operation);
    assign cmem_sel_en = (state == Operation);
    assign alu_en_d = (state == Operation);
    assign valid_out_d = (state == DONE);

    // =========================================================
    // Property 1: Reset correctness (FSM part)
    // fv_after_reset is high in the first clock cycle after
    // rst_n is released, so these checks are not vacuous even
    // if the tool keeps rst_n deasserted during the proof.
    // =========================================================
    reg fv_after_reset;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) fv_after_reset <= 1'b1;
        else        fv_after_reset <= 1'b0;
    end

    a_fsm_reset_state:
        assert property (@(posedge clk)
            fv_after_reset |-> (state == STB && cnt == 6'd0 &&
                                !alu_en && !valid_out));

    // =========================================================
    // Property 5: Control state correctness
    // =========================================================
    // Only the five encoded states are reachable.
    a_state_legal:
        assert property (@(posedge clk) disable iff (!rst_n)
            state <= DONE);

    // Transitions follow the protocol STB -> Load_c -> Wait_in
    // -> Operation (64 cycles) -> DONE -> Wait_in.
    a_stb_waits_for_load:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == STB) |=> (state == ($past(cload) ? Load_c : STB)));

    a_load_c_exit:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == Load_c) |=> (state == ($past(cload) ? Load_c : Wait_in)));

    a_wait_in_exit:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == Wait_in)
            |=> (state == ($past(rd_valid && rd_ready) ? Operation : Wait_in)));

    a_operation_counts:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == Operation && cnt != 6'd63)
            |=> (state == Operation && cnt == $past(cnt) + 6'd1));

    a_operation_to_done:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == Operation && cnt == 6'd63) |=> (state == DONE));

    a_done_to_wait_in:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == DONE) |=> (state == Wait_in));

    // The tap counter is idle (zero) outside Operation, so every
    // computation starts from tap 0.
    a_cnt_idle_outside_operation:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state != Operation) |-> (cnt == 6'd0));

    // Input is only accepted while waiting for a sample.
    a_ready_only_in_wait_in:
        assert property (@(posedge clk) disable iff (!rst_n)
            rd_ready == (state == Wait_in));

    // Computation starts only under valid conditions: entering
    // Operation requires a sample handshake in the previous cycle.
    a_operation_starts_on_handshake:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state != Operation) ##1 (state == Operation)
            |-> $past(rd_valid && rd_ready));

    // Computation never starts before coefficients were loaded.
    reg fv_coeff_loaded;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) fv_coeff_loaded <= 1'b0;
        else if (state == Load_c) fv_coeff_loaded <= 1'b1;
    end

    a_operation_after_load:
        assert property (@(posedge clk) disable iff (!rst_n)
            (state == Operation) |-> fv_coeff_loaded);

    // The MAC is enabled exactly one cycle after Operation.
    a_alu_en_follows_operation:
        assert property (@(posedge clk) disable iff (!rst_n)
            !fv_after_reset |-> (alu_en == $past(state == Operation)));

    // Output generation only after the 64th tap has completed:
    // valid_out is high only two cycles after Operation with cnt == 63.
    a_valid_after_last_tap:
        assert property (@(posedge clk) disable iff (!rst_n)
            valid_out |-> $past(state == Operation && cnt == 6'd63, 2));

    a_valid_out_single_cycle:
        assert property (@(posedge clk) disable iff (!rst_n)
            valid_out |=> !valid_out);

    // Covers: every state, and one full computation cycle.
    c_state_load_c:    cover property (@(posedge clk) disable iff (!rst_n) state == Load_c);
    c_state_wait_in:   cover property (@(posedge clk) disable iff (!rst_n) state == Wait_in);
    c_state_operation: cover property (@(posedge clk) disable iff (!rst_n) state == Operation);
    c_state_done:      cover property (@(posedge clk) disable iff (!rst_n) state == DONE);

    c_full_computation:
        cover property (@(posedge clk) disable iff (!rst_n)
            (state == Wait_in) ##1 (state == Operation)[*64]
            ##1 (state == DONE) ##1 (state == Wait_in));

    c_back_to_back:
        cover property (@(posedge clk) disable iff (!rst_n)
            (state == DONE) ##1 (state == Wait_in && rd_valid) ##1 (state == Operation));

endmodule