
`timescale 1ns/1ps

module async_fifo #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    input wire rst_n,

    // Write interface
    input wire wr_clk,
    input wire wr_en,
    input wire [DATA_WIDTH-1:0] wr_data,

    output wire full,
    output wire wr_ready,

    // Read interface
    input wire rd_clk,
    input wire rd_en,

    output wire [DATA_WIDTH-1:0] rd_data,
    output wire rd_valid,
    output wire empty,
    output wire rd_ready
);

    localparam PTR_WIDTH = ADDR_WIDTH + 1;

    // Local synchronized resets
    wire wr_rst_n;
    wire rd_rst_n;

    // Memory addresses
    wire [ADDR_WIDTH-1:0] wr_addr;
    wire [ADDR_WIDTH-1:0] rd_addr;

    // Local Gray pointers
    wire [PTR_WIDTH-1:0] wr_gray;
    wire [PTR_WIDTH-1:0] rd_gray;

    // Synchronized Gray pointers
    wire [PTR_WIDTH-1:0] wr_gray_sync;
    wire [PTR_WIDTH-1:0] rd_gray_sync;

    // Accepted operations
    wire wr_accept;
    wire rd_accept;

    // Interface readiness
    assign wr_ready = wr_rst_n && !full;
    assign rd_ready = rd_rst_n && !empty;

    // Write reset synchronizer
    fifo_reset_sync u_wr_reset (
        .clk(wr_clk),
        .arst_n(rst_n),
        .srst_n(wr_rst_n)
    );

    // Read reset synchronizer
    fifo_reset_sync u_rd_reset (
        .clk(rd_clk),
        .arst_n(rst_n),
        .srst_n(rd_rst_n)
    );

    // Read pointer crossing to write domain
    fifo_ptr_sync #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_sync_r2w (
        .dst_clk(wr_clk),
        .dst_rst_n(wr_rst_n),
        .src_gray(rd_gray),
        .dst_gray(rd_gray_sync)
    );

    // Write pointer crossing to read domain
    fifo_ptr_sync #(
        .PTR_WIDTH(PTR_WIDTH)
    ) u_sync_w2r (
        .dst_clk(rd_clk),
        .dst_rst_n(rd_rst_n),
        .src_gray(wr_gray),
        .dst_gray(wr_gray_sync)
    );

    // Write pointer controller
    fifo_wr_ctrl #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_wr_ctrl (
        .wr_clk(wr_clk),
        .wr_rst_n(wr_rst_n),
        .wr_en(wr_en),
        .rd_gray_sync(rd_gray_sync),
        .wr_addr(wr_addr),
        .wr_gray(wr_gray),
        .wr_accept(wr_accept),
        .full(full)
    );

    // Read pointer controller
    fifo_rd_ctrl #(
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_rd_ctrl (
        .rd_clk(rd_clk),
        .rd_rst_n(rd_rst_n),
        .rd_en(rd_en),
        .wr_gray_sync(wr_gray_sync),
        .rd_addr(rd_addr),
        .rd_gray(rd_gray),
        .rd_accept(rd_accept),
        .empty(empty)
    );

    // Dual-clock memory
    fifo_mem #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) u_mem (
        .wr_clk(wr_clk),
        .wr_accept(wr_accept),
        .wr_addr(wr_addr),
        .wr_data(wr_data),

        .rd_clk(rd_clk),
        .rd_rst_n(rd_rst_n),
        .rd_accept(rd_accept),
        .rd_addr(rd_addr),

        .rd_data(rd_data),
        .rd_valid(rd_valid)
    );

endmodule

