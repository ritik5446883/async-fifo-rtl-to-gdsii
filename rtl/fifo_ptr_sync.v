
`timescale 1ns/1ps

module fifo_ptr_sync #(
    parameter PTR_WIDTH = 5
)(
    input wire dst_clk,
    input wire dst_rst_n,

    input wire [PTR_WIDTH-1:0] src_gray,

    output reg [PTR_WIDTH-1:0] dst_gray
);

    reg [PTR_WIDTH-1:0] sync_stage1;

    always @(posedge dst_clk or negedge dst_rst_n) begin

        if (!dst_rst_n) begin
            sync_stage1 <= 0;
            dst_gray    <= 0;
        end
        else begin
            sync_stage1 <= src_gray;
            dst_gray    <= sync_stage1;
        end

    end

endmodule

