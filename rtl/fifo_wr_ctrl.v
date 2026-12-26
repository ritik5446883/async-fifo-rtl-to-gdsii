
`timescale 1ns/1ps

module fifo_wr_ctrl #(
    parameter ADDR_WIDTH = 4
)(
    input wire wr_clk,
    input wire wr_rst_n,

    input wire wr_en,

    // Read pointer from synchronizer
    input wire [ADDR_WIDTH:0] rd_gray_sync,

    output wire [ADDR_WIDTH-1:0] wr_addr,
    output reg  [ADDR_WIDTH:0] wr_gray,

    output wire wr_accept,
    output reg  full
);

    localparam PTR_WIDTH = ADDR_WIDTH + 1;

    // Invert the upper two Gray pointer bits
    localparam [PTR_WIDTH-1:0] FULL_MASK =
        {2'b11, {(ADDR_WIDTH-1){1'b0}}};

    reg [PTR_WIDTH-1:0] wr_bin;

    wire [PTR_WIDTH-1:0] wr_bin_next;
    wire [PTR_WIDTH-1:0] wr_gray_next;

    wire full_next;

    // Accept writes only when allowed
    assign wr_accept =
        wr_rst_n && wr_en && !full;

    // Next binary pointer
    assign wr_bin_next =
        wr_bin + wr_accept;

    // Binary to Gray conversion
    assign wr_gray_next =
        wr_bin_next ^ (wr_bin_next >> 1);

    // Current memory address
    assign wr_addr =
        wr_bin[ADDR_WIDTH-1:0];

    // Full detection
    assign full_next =
        (wr_gray_next ==
        (rd_gray_sync ^ FULL_MASK));

    // Sequential write-domain registers
    always @(posedge wr_clk or negedge wr_rst_n)
    begin

        if (!wr_rst_n) begin
            wr_bin  <= 0;
            wr_gray <= 0;
            full    <= 0;
        end

        else begin
            wr_bin  <= wr_bin_next;
            wr_gray <= wr_gray_next;
            full    <= full_next;
        end

    end

endmodule

