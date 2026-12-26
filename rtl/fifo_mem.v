
`timescale 1ns/1ps

module fifo_mem #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 4
)(
    // Write port
    input wire wr_clk,
    input wire wr_accept,
    input wire [ADDR_WIDTH-1:0] wr_addr,
    input wire [DATA_WIDTH-1:0] wr_data,

    // Read port
    input wire rd_clk,
    input wire rd_rst_n,
    input wire rd_accept,
    input wire [ADDR_WIDTH-1:0] rd_addr,

    output reg [DATA_WIDTH-1:0] rd_data,
    output reg rd_valid
);

    localparam DEPTH = 2**ADDR_WIDTH;

    // FIFO storage
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // Write clock domain
    always @(posedge wr_clk) begin

        if (wr_accept)
            mem[wr_addr] <= wr_data;

    end

    // Read clock domain
    always @(posedge rd_clk or negedge rd_rst_n)
    begin

        if (!rd_rst_n) begin
            rd_data  <= 0;
            rd_valid <= 0;
        end

        else begin

            rd_valid <= rd_accept;

            if (rd_accept)
                rd_data <= mem[rd_addr];

        end

    end

endmodule

