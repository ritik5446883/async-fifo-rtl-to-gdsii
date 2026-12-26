`timescale 1ns/1ps

interface fifo_if #(
    parameter DATA_WIDTH = 8
)(
    input logic wr_clk,
    input logic rd_clk
);

    logic rst_n;

    // Write-side signals
    logic                  wr_en;
    logic [DATA_WIDTH-1:0] wr_data;
    logic                  full;
    logic                  wr_ready;

    // Read-side signals
    logic                  rd_en;
    logic [DATA_WIDTH-1:0] rd_data;
    logic                  rd_valid;
    logic                  empty;
    logic                  rd_ready;


    // Write driver
    clocking wr_drv_cb @(negedge wr_clk);
        default input #1step output #0;

        output wr_en, wr_data;
        input wr_ready, full;
    endclocking


    // Write monitor
    clocking wr_mon_cb @(posedge wr_clk);
        default input #1step;

        input rst_n;
        input wr_en, wr_data;
        input wr_ready, full;
    endclocking


    // Read driver
    clocking rd_drv_cb @(negedge rd_clk);
        default input #1step output #0;

        output rd_en;
        input rd_ready, empty;
    endclocking


    // Read monitor
    clocking rd_mon_cb @(posedge rd_clk);

        input #1step rst_n;
        input #1step rd_en, rd_ready, empty;

        input #0 rd_data, rd_valid;

    endclocking

endinterface
