analyze -sv12 +define+FIR_FORMAL_END_TO_END \
    top_module.v sync_fifo.v shift_reg.v fsm.v cmem.v alu.v
elaborate -top top_module -bbox_mul 64
clock clk
reset ~rst_n
set_prove_time_limit 60s
prove -all
report