`timescale 1ns/1ps

module sync_fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH = 16
)(
    input  wire clk,
    input  wire rst_n,

    input  wire wr_en,
    input  wire [DATA_WIDTH-1:0] wr_data,

    input  wire rd_en,
    output reg  [DATA_WIDTH-1:0] rd_data,
    output reg  rd_valid,

    output wire full,
    output wire empty
);

    localparam ADDR_WIDTH = $clog2(DEPTH);
    localparam COUNT_WIDTH = $clog2(DEPTH+1);

    // FIFO memory
    reg [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // Address pointers
    reg [ADDR_WIDTH-1:0] wr_ptr;
    reg [ADDR_WIDTH-1:0] rd_ptr;

    // Occupancy counter
    reg [COUNT_WIDTH-1:0] count;

    // Status flags
    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    // Valid transactions
    wire wr_accept;
    wire rd_accept;

    assign wr_accept = wr_en && !full;
    assign rd_accept = rd_en && !empty;

    // Write operation
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= 0;
        end
        else if (wr_accept) begin
            mem[wr_ptr] <= wr_data;

            if (wr_ptr == DEPTH-1)
                wr_ptr <= 0;
            else
                wr_ptr <= wr_ptr + 1'b1;
        end
    end

    // Read operation
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rd_ptr   <= 0;
            rd_data  <= 0;
            rd_valid <= 0;
        end
        else begin
            rd_valid <= rd_accept;

            if (rd_accept) begin
                rd_data <= mem[rd_ptr];

                if (rd_ptr == DEPTH-1)
                    rd_ptr <= 0;
                else
                    rd_ptr <= rd_ptr + 1'b1;
            end
        end
    end

    // Occupancy counter
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            count <= 0;
        else begin
            case ({wr_accept, rd_accept})

                2'b10: count <= count + 1'b1;

                2'b01: count <= count - 1'b1;

                default: count <= count;

            endcase
        end
    end

endmodule

