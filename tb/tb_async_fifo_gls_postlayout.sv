
`timescale 1ns/1ps

module tb_async_fifo;

    localparam DATA_WIDTH = 8;
    localparam ADDR_WIDTH = 4;
    localparam DEPTH = 2**ADDR_WIDTH;

    // Independent clocks
    logic wr_clk = 0;
    logic rd_clk = 0;

    logic rst_n = 0;

    // Write interface
    logic wr_en = 0;
    logic [DATA_WIDTH-1:0] wr_data = 0;

    wire full;
    wire wr_ready;

    // Read interface
    logic rd_en = 0;

    wire [DATA_WIDTH-1:0] rd_data;
    wire rd_valid;
    wire empty;
    wire rd_ready;

    // Golden reference model
    logic [DATA_WIDTH-1:0] model[$];

    // Verification statistics
    integer accepted_writes = 0;
    integer accepted_reads  = 0;

    integer blocked_writes = 0;
    integer blocked_reads  = 0;

    // 100 MHz write clock
    always #5 wr_clk = ~wr_clk;

    // Approximately 71.43 MHz read clock
    // Phase offset prevents coincident rising edges
    initial begin
        #1;
        forever #7 rd_clk = ~rd_clk;
    end

    // DUT instantiation
    async_fifo dut (
        .rst_n(rst_n),

        .wr_clk(wr_clk),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .full(full),
        .wr_ready(wr_ready),

        .rd_clk(rd_clk),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .rd_valid(rd_valid),
        .empty(empty),
        .rd_ready(rd_ready)
    );

    // SDF annotation for timing gate-level simulation

initial begin
    $display("================================");
    $display("ANNOTATING SYNTHESIS SDF");
    $display("================================");

    $sdf_annotate(
        "../../physical_design/results/async_fifo_final.sdf",
        dut,
        ,
        "timing_sdf.log",
        "MAXIMUM"
    );
end
    // Write monitor
    always @(posedge wr_clk) begin

        if (rst_n) begin

            if (wr_en && wr_ready) begin

                // Check for illegal overflow
                if (model.size() >= DEPTH)
                    $fatal(1, "FIFO OVERFLOW");

                model.push_back(wr_data);

                accepted_writes++;

                $display(
                    "[WRITE] Time=%0t Data=%h Occupancy=%0d",
		    $time, wr_data, model.size()
                );

            end

            else if (wr_en && full) begin
                blocked_writes++;
            end

        end

    end

    // Read monitor and scoreboard
    always @(posedge rd_clk) begin : read_monitor

        logic expected_read;
        logic [DATA_WIDTH-1:0] expected_data;

        expected_read = rst_n &&
                        rd_en &&
                        rd_ready;

        if (expected_read) begin

            // Check for illegal underflow
            if (model.size() == 0)
                $fatal(1, "FIFO UNDERFLOW");

            expected_data = model.pop_front();

            accepted_reads++;

        end

        else if (rst_n && rd_en && empty) begin
            blocked_reads++;
        end

        // Wait for mapped output delays to settle
        #2ns;

        if (rst_n) begin

            // Validate read-valid signal
            if (rd_valid !== expected_read)
                $fatal(1, "RD_VALID MISMATCH");

            // Compare actual DUT output
            // with expected reference data
            if (expected_read) begin

                if (rd_data !== expected_data)
                    $fatal(1,
                        "DATA MISMATCH: Expected=%h Actual=%h",
                        expected_data, rd_data
                    );

                $display(
                    "[READ] Time=%0t Data=%h MATCH",
                    $time, rd_data
                );

            end

        end

    end

    // Generate multiple write requests
    task automatic write_burst(
        input integer num_words,
        input integer start_value
    );

        for (int i = 0; i < num_words; i++) begin

            @(negedge wr_clk);

            wr_en = 1;
            wr_data = start_value + i;

        end

        @(negedge wr_clk);
        wr_en = 0;

    endtask

    // Generate multiple read requests
    task automatic read_burst(
        input integer num_words
    );

        for (int i = 0; i < num_words; i++) begin

            @(negedge rd_clk);
            rd_en = 1;

        end

        @(negedge rd_clk);
        rd_en = 0;

    endtask

    // Main test sequence
    initial begin

        $dumpfile("async_fifo_postlayout.vcd");
        $dumpvars(0, tb_async_fifo);

        $display("=============================");
        $display("ASYNCHRONOUS FIFO VERIFICATION");
        $display("=============================");

        // Apply and release reset
        rst_n = 0;
        #37;
        rst_n = 1;

        // Allow local reset release
        repeat (5) @(negedge wr_clk);
        repeat (5) @(negedge rd_clk);

        // TC01: Reset verification
        if (empty !== 1'b1 ||
            full !== 1'b0 ||
            wr_ready !== 1'b1 ||
            rd_ready !== 1'b0)
            $fatal(1, "RESET TEST FAILED");

        $display("[PASS] TC01 Reset");

        // TC02: Read while empty
        read_burst(3);

        if (accepted_reads != 0 ||
            blocked_reads != 3)
            $fatal(1, "EMPTY READ TEST FAILED");

        $display("[PASS] TC02 Underflow protection");

        // TC03-TC05: Fill FIFO and try overflow
        write_burst(DEPTH + 2, 8'h10);

        if (accepted_writes != DEPTH ||
            blocked_writes != 2 ||
            full !== 1'b1)
            $fatal(1, "FIFO FULL TEST FAILED");

        $display("[PASS] TC03 FIFO fill");
        $display("[PASS] TC04 Overflow protection");
        $display("[PASS] TC05 Full flag");

        // Allow write pointer synchronization
        repeat (4) @(negedge rd_clk);

        // TC06-TC08: Read and drain FIFO
        read_burst(DEPTH + 2);

        if (model.size() != 0 ||
            accepted_reads != DEPTH ||
            empty !== 1'b1)
            $fatal(1, "FIFO DRAIN TEST FAILED");

        $display("[PASS] TC06 Data integrity");
        $display("[PASS] TC07 FIFO drain");
        $display("[PASS] TC08 Empty flag");

        // Wait until write side recognizes space
        wait (wr_ready === 1'b1);

        // TC09: Extended pointer wraparound
        write_burst(DEPTH, 8'h40);

        repeat (4) @(negedge rd_clk);

        read_burst(DEPTH);

        if (model.size() != 0 ||
            accepted_writes != 2*DEPTH ||
            accepted_reads != 2*DEPTH)
            $fatal(1, "WRAPAROUND TEST FAILED");

        $display("[PASS] TC09 Pointer wraparound");

        wait (wr_ready === 1'b1);

        // TC10: Concurrent writing and reading
        fork

            write_burst(3*DEPTH, 8'h80);

            read_burst(4*DEPTH);

        join

        // Allow synchronized pointer updates
        repeat (4) @(negedge rd_clk);

        // Drain remaining data
        read_burst(DEPTH + 4);

        if (model.size() != 0 ||
            empty !== 1'b1)
            $fatal(1, "CONCURRENT TEST FAILED");

        $display("[PASS] TC10 Concurrent transactions");

        // TC11: Final transaction accounting
        if (accepted_writes != accepted_reads)
            $fatal(1, "TRANSACTION COUNT MISMATCH");

        $display("[PASS] TC11 Transaction accounting");

        $display("=============================");
        $display("ALL DIRECTED TESTS PASSED");
        $display("Accepted writes = %0d", accepted_writes);
        $display("Accepted reads  = %0d", accepted_reads);
        $display("Blocked writes  = %0d", blocked_writes);
        $display("Blocked reads   = %0d", blocked_reads);
        $display("Remaining words = %0d", model.size());
        $display("=============================");

        $finish;

    end

    // Global simulation timeout
    initial begin
        #100000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

endmodule

