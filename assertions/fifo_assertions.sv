
`timescale 1ns/1ps

module fifo_assertions #(
    parameter ADDR_WIDTH = 4
)(
    input wire wr_clk,
    input wire rd_clk,

    input wire wr_rst_n,
    input wire rd_rst_n,

    input wire wr_en,
    input wire rd_en,

    input wire full,
    input wire empty,

    input wire wr_ready,
    input wire rd_ready,

    input wire wr_accept,
    input wire rd_accept,

    input wire rd_valid,

    input wire [ADDR_WIDTH:0] wr_bin,
    input wire [ADDR_WIDTH:0] rd_bin,

    input wire [ADDR_WIDTH:0] wr_gray,
    input wire [ADDR_WIDTH:0] rd_gray,

    input wire [ADDR_WIDTH:0] wr_gray_sync,
    input wire [ADDR_WIDTH:0] rd_gray_sync,

    input wire [ADDR_WIDTH:0] wr_sync_stage1,
    input wire [ADDR_WIDTH:0] rd_sync_stage1
);

    localparam PTR_WIDTH = ADDR_WIDTH + 1;

    localparam [PTR_WIDTH-1:0] ONE =
        {{(PTR_WIDTH-1){1'b0}}, 1'b1};

    localparam [PTR_WIDTH-1:0] FULL_MASK =
        {2'b11, {(ADDR_WIDTH-1){1'b0}}};

    // ==============================
    // WRITE DOMAIN ASSERTIONS
    // ==============================

    // Write acceptance protocol
    ap_wr_accept:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        wr_accept == (wr_en && wr_ready)
    )
    else $fatal(1, "SVA_FAIL: Write acceptance");

    // Overflow protection
    ap_no_overflow:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        full |-> !wr_accept
    )
    else $fatal(1, "SVA_FAIL: Overflow");

    // Binary pointer increment
    ap_wr_increment:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        (wr_rst_n && wr_accept)
        |=> (wr_bin == ($past(wr_bin) + ONE))
    )
    else $fatal(1, "SVA_FAIL: Write pointer increment");

    // Binary pointer hold
    ap_wr_hold:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        (wr_rst_n && !wr_accept)
        |=> $stable(wr_bin)
    )
    else $fatal(1, "SVA_FAIL: Write pointer hold");

    // Binary to Gray encoding
    ap_wr_gray_encoding:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        wr_gray == (wr_bin ^ (wr_bin >> 1))
    )
    else $fatal(1, "SVA_FAIL: Write Gray encoding");

    // Exactly one Gray bit changes
    ap_wr_gray_transition:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        (wr_rst_n && wr_accept)
        |=> $onehot(wr_gray ^ $past(wr_gray))
    )
    else $fatal(1, "SVA_FAIL: Write Gray transition");

    // Hold Gray pointer if no write
    ap_wr_gray_hold:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        (wr_rst_n && !wr_accept)
        |=> $stable(wr_gray)
    )
    else $fatal(1, "SVA_FAIL: Write Gray hold");

    // Full flag generation
    ap_full_flag:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        wr_rst_n
        |=> (full ==
            (wr_gray == ($past(rd_gray_sync)
                         ^ FULL_MASK)))
    )
    else $fatal(1, "SVA_FAIL: Full flag");

    // Read pointer synchronization
    // into the write clock domain
    ap_r2w_sync:
    assert property (
        @(posedge wr_clk)
        disable iff (!wr_rst_n)
        wr_rst_n
        |=> ((rd_sync_stage1 == $past(rd_gray)) &&
             (rd_gray_sync == $past(rd_sync_stage1)))
    )
    else $fatal(1, "SVA_FAIL: Read-to-write sync");

    // ==============================
    // READ DOMAIN ASSERTIONS
    // ==============================

    // Read acceptance protocol
    ap_rd_accept:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        rd_accept == (rd_en && rd_ready)
    )
    else $fatal(1, "SVA_FAIL: Read acceptance");

    // Underflow protection
    ap_no_underflow:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        empty |-> !rd_accept
    )
    else $fatal(1, "SVA_FAIL: Underflow");

    // Binary pointer increment
    ap_rd_increment:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        (rd_rst_n && rd_accept)
        |=> (rd_bin == ($past(rd_bin) + ONE))
    )
    else $fatal(1, "SVA_FAIL: Read pointer increment");

    // Binary pointer hold
    ap_rd_hold:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        (rd_rst_n && !rd_accept)
        |=> $stable(rd_bin)
    )
    else $fatal(1, "SVA_FAIL: Read pointer hold");

    // Binary to Gray encoding
    ap_rd_gray_encoding:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        rd_gray == (rd_bin ^ (rd_bin >> 1))
    )
    else $fatal(1, "SVA_FAIL: Read Gray encoding");

    // Exactly one Gray bit changes
    ap_rd_gray_transition:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        (rd_rst_n && rd_accept)
        |=> $onehot(rd_gray ^ $past(rd_gray))
    )
    else $fatal(1, "SVA_FAIL: Read Gray transition");

    // Hold Gray pointer if no read
    ap_rd_gray_hold:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        (rd_rst_n && !rd_accept)
        |=> $stable(rd_gray)
    )
    else $fatal(1, "SVA_FAIL: Read Gray hold");

    // Empty flag generation
    ap_empty_flag:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        rd_rst_n
        |=> (empty ==
            (rd_gray == $past(wr_gray_sync)))
    )
    else $fatal(1, "SVA_FAIL: Empty flag");

    // Write pointer synchronization
    // into the read clock domain
    ap_w2r_sync:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        rd_rst_n
        |=> ((wr_sync_stage1 == $past(wr_gray)) &&
             (wr_gray_sync == $past(wr_sync_stage1)))
    )
    else $fatal(1, "SVA_FAIL: Write-to-read sync");

    // Registered read-valid behavior
    ap_rd_valid:
    assert property (
        @(posedge rd_clk)
        disable iff (!rd_rst_n)
        rd_rst_n
        |=> (rd_valid == $past(rd_accept))
    )
    else $fatal(1, "SVA_FAIL: Read valid");

    // Track exercised accepted transactions
    integer wr_hits = 0;
    integer rd_hits = 0;

    always @(posedge wr_clk)
        if (wr_rst_n && wr_accept)
            wr_hits++;

    always @(posedge rd_clk)
        if (rd_rst_n && rd_accept)
            rd_hits++;

    final begin
        $display("[SVA] Accepted write events = %0d",
                 wr_hits);
        $display("[SVA] Accepted read events = %0d",
                 rd_hits);
    end

endmodule


// Attach assertions to every async_fifo instance
bind async_fifo fifo_assertions #(
    .ADDR_WIDTH(ADDR_WIDTH)
) u_fifo_assertions (
    .wr_clk(wr_clk),
    .rd_clk(rd_clk),

    .wr_rst_n(wr_rst_n),
    .rd_rst_n(rd_rst_n),

    .wr_en(wr_en),
    .rd_en(rd_en),

    .full(full),
    .empty(empty),

    .wr_ready(wr_ready),
    .rd_ready(rd_ready),

    .wr_accept(wr_accept),
    .rd_accept(rd_accept),

    .rd_valid(rd_valid),

    .wr_bin(u_wr_ctrl.wr_bin),
    .rd_bin(u_rd_ctrl.rd_bin),

    .wr_gray(wr_gray),
    .rd_gray(rd_gray),

    .wr_gray_sync(wr_gray_sync),
    .rd_gray_sync(rd_gray_sync),

    .wr_sync_stage1(u_sync_w2r.sync_stage1),
    .rd_sync_stage1(u_sync_r2w.sync_stage1)
);

