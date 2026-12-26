
# ===================================
# ASYNCHRONOUS FIFO CDC CONSTRAINTS
# ===================================

# Maximum delay budget:
# Write clock domain to read clock domain

set_max_delay -ignore_clock_latency \
    -from [get_clocks WR_CLK] \
    -to [get_clocks RD_CLK] \
    10.000

# Maximum delay budget:
# Read clock domain to write clock domain

set_max_delay -ignore_clock_latency \
    -from [get_clocks RD_CLK] \
    -to [get_clocks WR_CLK] \
    10.000

# Asynchronous cross-domain hold relationships
# are not meaningful as ordinary synchronous
# launch/capture hold constraints.

set_false_path -hold \
    -from [get_clocks WR_CLK] \
    -to [get_clocks RD_CLK]

set_false_path -hold \
    -from [get_clocks RD_CLK] \
    -to [get_clocks WR_CLK]

# External asynchronous reset exception.
# Limited to the reset synchronizer registers.

set_false_path \
    -from [get_ports rst_n] \
   
