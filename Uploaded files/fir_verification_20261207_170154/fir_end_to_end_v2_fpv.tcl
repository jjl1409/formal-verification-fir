# End-to-end FIR proof, version 2.
# FIR_REF_SHARED_PRODUCT makes the reference accumulate the product of
# the operands presented to the MAC. a_reference_operand_bits (16
# instances) proves those operands equal the reference sample and
# coefficient bit for bit, and a_fir_acc_inv proves the accumulators
# and dout match. No two-multiplier equivalence is needed.
# Run with:
#   jg -batch -proj jg_e2e_v2 fir_end_to_end_v2_fpv.tcl | tee e2e_v2.log

analyze -sv12 +define+FIR_FORMAL_END_TO_END +define+FIR_REF_SHARED_PRODUCT \
    top_module.v sync_fifo.v shift_reg.v fsm.v cmem.v alu.v
elaborate -top top_module -bbox_mul 64
clock clk
reset ~rst_n

# Key properties first, so their result is visible early in the log.
set_prove_time_limit 1200s
if {[catch {prove -property {*a_reference_operand_bits *a_fir_acc_inv}} msg]} {
    puts "NOTE: targeted prove failed: $msg"
}

# Then everything, for the full results table.
set_prove_time_limit 600s
prove -all
report
