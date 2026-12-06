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

endmodule