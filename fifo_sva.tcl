# ----------------------------------------
#  Copyright (c) 2017 Cadence Design Systems, Inc. All Rights
#  Reserved.  Unpublished -- rights reserved under the copyright 
#  laws of the United States.
# ----------------------------------------
#

# Analyze design under verification files
# set ROOT_PATH ../designs/reference_design/verilog_sva
# set RTL_PATH ${ROOT_PATH}/source/design
# set PROP_PATH ${ROOT_PATH}/source/properties

# jg -fpv fifo_sva.tcl -proj ~/jgproject

analyze -sv12 fifo.sv

# # Analyze property files
# analyze -sva \
#   ${PROP_PATH}/bindings.sva \
#   ${PROP_PATH}/v_arbiter.sva \
#   ${PROP_PATH}/v_bridge.sva \
#   ${PROP_PATH}/v_ingress.sva \
#   ${PROP_PATH}/v_egress.sva \
#   ${PROP_PATH}/v_port_select.sva
  
# Elaborate design and properties
elaborate -top fifo

# Set up Clocks and Resets
clock clk
reset rst

# Get design information to check general complexity
get_design_info

# Prove properties
prove -all

# Report proof results
report

