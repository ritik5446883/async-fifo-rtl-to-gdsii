# ==========================================
# Asynchronous FIFO I/O Timing Constraints
# Technology: GPDK 90nm
# ==========================================

# Input transition: 100 ps = 0.100 ns

set_input_transition 0.100 \
    [get_ports {wr_en rd_en rst_n}]

set_input_transition 0.100 \
    [get_ports wr_data*]

# Output load: 10 fF = 0.010 pF

set_load 0.010 [all_outputs]
