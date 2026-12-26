-sv
-uvm
-access +rwc

+incdir+verification/uvm

rtl/fifo_reset_sync.v
rtl/fifo_ptr_sync.v
rtl/fifo_wr_ctrl.v
rtl/fifo_rd_ctrl.v
rtl/fifo_mem.v
rtl/async_fifo.v

verification/uvm/fifo_if.sv
verification/uvm/fifo_uvm_pkg.sv
verification/uvm/tb_fifo_uvm_virtual.sv
verification/uvm/tb_fifo_uvm_regression.sv

-top tb_fifo_uvm_regression
