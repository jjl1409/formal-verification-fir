# Staged end-to-end proof of the FIR numerical result.
# Each stage proves a few lemmas, marks them as helpers, and the next
# stage proves the following lemmas using them. Run with:
#   jg -batch -proj jg_e2e_helpers fir_end_to_end_helpers_fpv.tcl | tee e2e_helpers.log

analyze -sv12 +define+FIR_FORMAL_END_TO_END \
    top_module.v sync_fifo.v shift_reg.v fsm.v cmem.v alu.v
elaborate -top top_module -bbox_mul 64
clock clk
reset ~rst_n

# Prove a list of properties, using proven helpers when the tool
# supports it; fall back to a plain prove otherwise.
proc stage {name limit props} {
    puts "\n================ STAGE: $name ================"
    set_prove_time_limit $limit
    if {[catch {prove -property $props -with_helpers} msg]} {
        puts "NOTE: prove -with_helpers not accepted ($msg); proving without it"
        if {[catch {prove -property $props} msg2]} {
            puts "NOTE: stage $name could not run: $msg2"
        }
    }
}

# Mark properties as helpers (lemmas) for later stages.
proc helpers {props} {
    if {[catch {assert -set_helper $props} msg]} {
        puts "NOTE: assert -set_helper failed for {$props}: $msg"
    }
}

# Stage 1: control/reference alignment and stored-data agreement.
set s1 {
    *a_fir_dispatch_matches
    *a_fir_input_ready
    *a_fir_output_schedule
    *a_fir_cycles_track_fsm
    *a_fir_alu_en_tracks
    *a_fir_active_configured
    *a_reference_state_matches
    *a_outstanding_matches
}
stage "1 alignment" 600s $s1
helpers $s1

# Stage 2: the MAC operands are the right storage entries, and they
# equal the reference sample and coefficient.
set s2 {
    *a_fir_operand_regs
    *a_fir_reference_operands
}
stage "2 operands" 900s $s2
helpers $s2

# Stage 3: equal operands give equal products.
set s3 {
    *a_fir_products_match
    *a_fir_sums_start_at_zero
    *a_fir_sums_stay_equal
}
stage "3 products" 1800s $s3
helpers $s3

# Stage 4: accumulators stay equal for the whole computation.
set s4 {
    *a_fir_acc_match_ext
    *a_fir_accumulators_match
}
stage "4 accumulators" 1800s $s4
helpers $s4

# Stage 5: the final 16-bit output equals the reference.
set s5 {
    *a_fir_output_value
    *c_fir_nonzero_output
}
stage "5 output" 1800s $s5

# Everything else in the design, for a complete table.
set_prove_time_limit 600s
prove -all
report
