
`timescale 1ps/1ps

// Depth 2, width 1
module tb_fifo_d2_w1;

    tb_async_fifo_param #(
        .DATA_WIDTH(1),
        .ADDR_WIDTH(1)
    ) test();

endmodule


// Depth 4, width 4
module tb_fifo_d4_w4;

    tb_async_fifo_param #(
        .DATA_WIDTH(4),
        .ADDR_WIDTH(2)
    ) test();

endmodule


// Depth 8, width 8
module tb_fifo_d8_w8;

    tb_async_fifo_param #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(3)
    ) test();

endmodule


// Depth 16, width 8
module tb_fifo_d16_w8;

    tb_async_fifo_param #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(4)
    ) test();

endmodule


// Depth 16, width 16
module tb_fifo_d16_w16;

    tb_async_fifo_param #(
        .DATA_WIDTH(16),
        .ADDR_WIDTH(4)
    ) test();

endmodule


// Depth 32, width 32
module tb_fifo_d32_w32;

    tb_async_fifo_param #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(5)
    ) test();

endmodule


// Depth 64, width 8
module tb_fifo_d64_w8;

    tb_async_fifo_param #(
        .DATA_WIDTH(8),
        .ADDR_WIDTH(6)
    ) test();

endmodule

