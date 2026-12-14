analyze -sv12 sync_fifo.v
elaborate -top sync_fifo
clock clk
reset ~rst_n
set_prove_time_limit 60s
prove -all
report
