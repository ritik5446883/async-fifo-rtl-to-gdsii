
`timescale 1ns/1ps

module fifo_coverage #(
    parameter DATA_WIDTH = 8,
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

    input wire wr_accept,
    input wire rd_accept,

    input wire [ADDR_WIDTH-1:0] wr_addr,
    input wire [ADDR_WIDTH-1:0] rd_addr,

    input wire [ADDR_WIDTH:0] wr_bin,
    input wire [ADDR_WIDTH:0] rd_bin,

    input wire [DATA_WIDTH-1:0] wr_data
);

    localparam DEPTH = 2**ADDR_WIDTH;

    localparam [ADDR_WIDTH:0] PTR_MAX =
        {(ADDR_WIDTH+1){1'b1}};

    localparam [DATA_WIDTH-1:0] DATA_MAX =
        {DATA_WIDTH{1'b1}};

    // ===============================
    // WRITE DOMAIN COVERAGE
    // ===============================

    covergroup write_cg with function sample(
        bit req,
        bit flag_full,
        bit accepted,
        logic [ADDR_WIDTH-1:0] addr,
        logic [ADDR_WIDTH:0] bin_ptr,
        logic [DATA_WIDTH-1:0] data
    );

        option.per_instance = 1;

        // Write request coverage
        cp_request: coverpoint req {

            bins idle    = {0};
            bins request = {1};

        }

        // Full flag coverage
        cp_full: coverpoint flag_full {

            bins not_full = {0};
            bins is_full  = {1};

        }

        // Write acceptance coverage
        cp_accept: coverpoint accepted {

            bins rejected_or_idle = {0};
            bins accepted_write   = {1};

        }

        // Every memory address
        cp_address: coverpoint addr
            iff (accepted) {

            bins addresses[] =
                {[0:DEPTH-1]};

        }

        // Extended pointer rollover
        cp_wrap: coverpoint (bin_ptr == PTR_MAX)
            iff (accepted) {

            bins normal   = {0};
            bins rollover = {1};

        }

        // Special data patterns
        cp_data: coverpoint data
            iff (accepted) {

            bins all_zero = {0};
            bins all_one  = {DATA_MAX};

            bins other_data =
                {[1:DATA_MAX-1]};

        }

        // Request and full combinations
        cx_request_full:
            cross cp_request, cp_full;

    endgroup


    // ===============================
    // READ DOMAIN COVERAGE
    // ===============================

    covergroup read_cg with function sample(
        bit req,
        bit flag_empty,
        bit accepted,
        logic [ADDR_WIDTH-1:0] addr,
        logic [ADDR_WIDTH:0] bin_ptr
    );

        option.per_instance = 1;

        // Read request coverage
        cp_request: coverpoint req {

            bins idle    = {0};
            bins request = {1};

        }

        // Empty flag coverage
        cp_empty: coverpoint flag_empty {

            bins not_empty = {0};
            bins is_empty  = {1};

        }

        // Read acceptance coverage
        cp_accept: coverpoint accepted {

            bins rejected_or_idle = {0};
            bins accepted_read    = {1};

        }

        // Every memory address
        cp_address: coverpoint addr
            iff (accepted) {

            bins addresses[] =
                {[0:DEPTH-1]};

        }

        // Extended pointer rollover
        cp_wrap: coverpoint (bin_ptr == PTR_MAX)
            iff (accepted) {

            bins normal   = {0};
            bins rollover = {1};

        }

        // Request and empty combinations
        cx_request_empty:
            cross cp_request, cp_empty;

    endgroup

    // Create covergroup instances
    write_cg wr_cov = new();
    read_cg  rd_cov = new();

    // Sample write-domain coverage
    always @(posedge wr_clk) begin

        if (wr_rst_n) begin

            wr_cov.sample(
                wr_en,
                full,
                wr_accept,
                wr_addr,
                wr_bin,
                wr_data
            );

        end

    end

    // Sample read-domain coverage
    always @(posedge rd_clk) begin

        if (rd_rst_n) begin

            rd_cov.sample(
                rd_en,
                empty,
                rd_accept,
                rd_addr,
                rd_bin
            );

        end

    end

    // Report coverage at simulation end
    final begin

        $display("==============================");
        $display("FUNCTIONAL COVERAGE REPORT");

        $display("Write coverage = %0.2f%%",
            wr_cov.get_inst_coverage());

        $display("Read coverage  = %0.2f%%",
            rd_cov.get_inst_coverage());

        $display("==============================");

    end

endmodule


// Bind coverage module to the asynchronous FIFO
bind async_fifo fifo_coverage #(
    .DATA_WIDTH(DATA_WIDTH),
    .ADDR_WIDTH(ADDR_WIDTH)
) u_fifo_coverage (

    .wr_clk(wr_clk),
    .rd_clk(rd_clk),

    .wr_rst_n(wr_rst_n),
    .rd_rst_n(rd_rst_n),

    .wr_en(wr_en),
    .rd_en(rd_en),

    .full(full),
    .empty(empty),

    .wr_accept(wr_accept),
    .rd_accept(rd_accept),

    .wr_addr(wr_addr),
    .rd_addr(rd_addr),

    .wr_bin(u_wr_ctrl.wr_bin),
    .rd_bin(u_rd_ctrl.rd_bin),

    .wr_data(wr_data)

);

