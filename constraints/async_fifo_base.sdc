
# =======================================
# ASYNCHRONOUS FIFO BASE TIMING CONSTRAINTS
# Intended SDC time unit: ns
# =======================================

# Write clock: 100 MHz
create_clock -name WR_CLK \
    -period 10.000 \
    -waveform {0.000 5.000} \
    [get_ports wr_clk]

# Read clock: approximately 71.43 MHz
create_clock -name RD_CLK \
    -period 14.000 \
    -waveform {0.000 7.000} \
    [get_ports rd_clk]

# Clock uncertainty
set_clock_uncertainty -setup 0.20 \
    [get_clocks {WR_CLK RD_CLK}]

set_clock_uncertainty -hold 0.05 \
    [get_clocks {WR_CLK RD_CLK}]

# Write-domain input timing
set_input_delay -clock [get_clocks WR_CLK] \
    -max 1.0 [get_ports {wr_en wr_data*}]

set_input_delay -clock [get_clocks WR_CLK] \
    -min 0.1 [get_ports {wr_en wr_data*}]

# Read-domain input timing
set_input_delay -clock [get_clocks RD_CLK] \
    -max 1.0 [get_ports rd_en]

set_input_delay -clock [get_clocks RD_CLK] \
    -min 0.1 [get_ports rd_en]

# Write-domain output timing
set_output_delay -clock [get_clocks WR_CLK] \
    -max 1.0 [get_ports {full wr_ready}]

set_output_delay -clock [get_clocks WR_CLK] \
    -min 0.0 [get_ports {full wr_ready}]

# Read-domain output timing
set_output_delay -clock [get_clocks RD_CLK] \
    -max 1.0 \
    [get_ports {rd_data* rd_valid empty rd_ready}]

set_output_delay -clock [get_clocks RD_CLK] \
    -min 0.0 \
    [get_ports {rd_data* rd_valid empty rd_ready}]

# CDC and reset-specific timing exceptions
# will be added separately after identifying
# the exact design objects.

