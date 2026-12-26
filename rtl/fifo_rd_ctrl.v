
`timescale 1ns/1ps

module fifo_rd_ctrl #(
    parameter ADDR_WIDTH = 4
)(
    input wire rd_clk,
    input wire rd_rst_n,

    input wire rd_en,

    input wire [ADDR_WIDTH:0] wr_gray_sync,

    output wire [ADDR_WIDTH-1:0] rd_addr,
    output reg  [ADDR_WIDTH:0] rd_gray,

    output wire rd_accept,
    output reg empty
);

    localparam PTR_WIDTH = ADDR_WIDTH + 1;

    reg [PTR_WIDTH-1:0] rd_bin;

    wire [PTR_WIDTH-1:0] rd_bin_next;
    wire [PTR_WIDTH-1:0] rd_gray_next;

    wire empty_next;

    // Read acceptance logic
    assign rd_accept =
        rd_rst_n && rd_en && !empty;

    // Next binary pointer
    assign rd_bin_next =
        rd_bin + rd_accept;

    // Binary-to-Gray conversion
    assign rd_gray_next =
        rd_bin_next ^ (rd_bin_next >> 1);

    // Memory read address
    assign rd_addr =
        rd_bin[ADDR_WIDTH-1:0];

    // Empty flag generation
    assign empty_next =
        (rd_gray_next == wr_gray_sync);

    // Sequential read-domain registers
    always @(posedge rd_clk or negedge rd_rst_n)
    begin
        if (!rd_rst_n) begin
            rd_bin  <= 0;
            rd_gray <= 0;
            empty   <= 1;
        end
        else begin
            rd_bin  <= rd_bin_next;
            rd_gray <= rd_gray_next;
            empty   <= empty_next;
        end
    end

endmodule

