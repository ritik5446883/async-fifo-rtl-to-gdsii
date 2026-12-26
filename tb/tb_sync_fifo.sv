
`timescale 1ns/1ps

module tb_sync_fifo;

    parameter DATA_WIDTH = 8;
    parameter DEPTH = 4;

    // DUT signals
    logic clk = 0;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [DATA_WIDTH-1:0] wr_data = 0;

    wire [DATA_WIDTH-1:0] rd_data;
    wire rd_valid;
    wire full;
    wire empty;

    // Golden reference model
    logic [DATA_WIDTH-1:0] model[$];

    integer checks = 0;

    // Clock generation: 100 MHz
    always #5 clk = ~clk;

    // DUT instantiation
    sync_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .rd_valid(rd_valid),
        .full(full),
        .empty(empty)
    );

    // Drive one transaction and check result
    task automatic drive_check(
        input bit w,
        input bit r,
        input logic [DATA_WIDTH-1:0] data
    );

        integer previous_count;
        bit expected_write;
        bit expected_read;

        logic [DATA_WIDTH-1:0] expected_data;

        begin
            // Drive inputs on falling edge
            @(negedge clk);

            wr_en   = w;
            rd_en   = r;
            wr_data = data;

            previous_count = model.size();

            // Expected accepted operations
            expected_write = w &&
                             (previous_count < DEPTH);

            expected_read = r &&
                            (previous_count > 0);

            // Reference model operation
            if (expected_read)
                expected_data = model.pop_front();

            if (expected_write)
                model.push_back(data);

            // Wait for DUT sequential updates
            @(posedge clk);
            #1;

            checks = checks + 1;

            // Check read-valid signal
            if (rd_valid !== expected_read)
                $fatal(1, "READ VALID MISMATCH");

            // Check output data
            if (expected_read) begin
                if (rd_data !== expected_data)
                    $fatal(1,
                        "DATA MISMATCH: Expected=%h Actual=%h",
                        expected_data, rd_data);
            end

            // Check full flag
            if (full !== (model.size() == DEPTH))
                $fatal(1, "FULL FLAG MISMATCH");

            // Check empty flag
            if (empty !== (model.size() == 0))
                $fatal(1, "EMPTY FLAG MISMATCH");

            $display(
                "[PASS] Check=%0d WR=%b RD=%b Occupancy=%0d FULL=%b EMPTY=%b",
                checks, w, r, model.size(), full, empty
            );

        end

    endtask

    // Main verification sequence
    initial begin

        $dumpfile("sim/sync_fifo.vcd");
        $dumpvars(0, tb_sync_fifo);

        $display("===== SYNCHRONOUS FIFO TEST =====");

        // Reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        #1;

        if (empty !== 1'b1 ||
            full !== 1'b0 ||
            rd_valid !== 1'b0)
            $fatal(1, "RESET TEST FAILED");

        $display("[PASS] Reset test");

        // Idle
        drive_check(0, 0, 8'h00);

        // Underflow attempt
        drive_check(0, 1, 8'h00);

        // Fill FIFO
        drive_check(1, 0, 8'h11);
        drive_check(1, 0, 8'h22);
        drive_check(1, 0, 8'h33);
        drive_check(1, 0, 8'h44);

        // Overflow attempt
        drive_check(1, 0, 8'h99);

        // Simultaneous read and write at full
        drive_check(1, 1, 8'hAA);

        // Simultaneous normal read and write
        drive_check(1, 1, 8'h55);

        // Drain FIFO
        drive_check(0, 1, 8'h00);
        drive_check(0, 1, 8'h00);
        drive_check(0, 1, 8'h00);

        // Simultaneous read and write at empty
        drive_check(1, 1, 8'h66);

        // Read remaining data
        drive_check(0, 1, 8'h00);

        // Final idle
        drive_check(0, 0, 8'h00);

        $display("==============================");
        $display("ALL DIRECTED TESTS PASSED");
        $display("Transactions checked: %0d", checks);
        $display("==============================");

        $finish;

    end

endmodule

