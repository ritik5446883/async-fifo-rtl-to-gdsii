
`timescale 1ps/1ps

module tb_async_fifo_random;

    localparam DATA_WIDTH = 8;
    localparam ADDR_WIDTH = 4;
    localparam DEPTH = 2**ADDR_WIDTH;

    // Configurable clock half-periods in ps
    integer wr_half_ps = 5000;
    integer rd_half_ps = 7000;

    integer num_cycles = 1000;

    bit config_done = 0;

    logic wr_clk = 0;
    logic rd_clk = 0;
    logic rst_n = 0;

    logic wr_en = 0;
    logic rd_en = 0;

    logic [DATA_WIDTH-1:0] wr_data = 0;

    wire [DATA_WIDTH-1:0] rd_data;

    wire full;
    wire empty;

    wire wr_ready;
    wire rd_ready;
    wire rd_valid;

    // Reference queue
    logic [DATA_WIDTH-1:0] model[$];

    integer accepted_writes = 0;
    integer accepted_reads  = 0;

    integer blocked_writes = 0;
    integer blocked_reads  = 0;

    integer max_occupancy = 0;

    // Runtime configuration
    initial begin

        if (!$value$plusargs(
            "WR_HALF_PS=%d", wr_half_ps))
            wr_half_ps = 5000;

        if (!$value$plusargs(
            "RD_HALF_PS=%d", rd_half_ps))
            rd_half_ps = 7000;

        if (!$value$plusargs(
            "NUM_CYCLES=%d", num_cycles))
            num_cycles = 1000;

        // Even half-periods and a 1 ps
        // read-clock offset prevent
        // coincident sampling edges.
        if (wr_half_ps < 2 ||
            rd_half_ps < 2 ||
            wr_half_ps % 2 != 0 ||
            rd_half_ps % 2 != 0 ||
            num_cycles < 1)
            $fatal(1, "INVALID CONFIGURATION");

        config_done = 1;

    end

    // Write clock
    initial begin

        wait(config_done);

        forever #(wr_half_ps)
            wr_clk = ~wr_clk;

    end

    // Read clock
    initial begin

        wait(config_done);

        #1;

        forever #(rd_half_ps)
            rd_clk = ~rd_clk;

    end

    // DUT
    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .rst_n(rst_n),

        .wr_clk(wr_clk),
        .wr_en(wr_en),
        .wr_data(wr_data),
        .wr_ready(wr_ready),
        .full(full),

        .rd_clk(rd_clk),
        .rd_en(rd_en),
        .rd_data(rd_data),
        .rd_valid(rd_valid),
        .rd_ready(rd_ready),
        .empty(empty)
    );

    // Write monitor
    always @(posedge wr_clk) begin

        if (rst_n) begin

            if ($isunknown({full, wr_ready}))
                $fatal(1, "UNKNOWN WRITE STATUS");

            if (wr_en && wr_ready) begin

                if (model.size() >= DEPTH)
                    $fatal(1, "ILLEGAL OVERFLOW");

                model.push_back(wr_data);

                accepted_writes++;

                if (model.size() > max_occupancy)
                    max_occupancy = model.size();

            end

            else if (wr_en)
                blocked_writes++;

        end

    end

    // Read monitor and scoreboard
    always @(posedge rd_clk) begin : read_monitor

        logic expected_read;
        logic [DATA_WIDTH-1:0] expected_data;

        if (rst_n &&
            $isunknown({empty, rd_ready}))
            $fatal(1, "UNKNOWN READ STATUS");

        expected_read =
            rst_n && rd_en && rd_ready;

        if (expected_read) begin

            if (model.size() == 0)
                $fatal(1, "ILLEGAL UNDERFLOW");

            expected_data = model.pop_front();

            accepted_reads++;

        end

        else if (rst_n && rd_en)
            blocked_reads++;

        // Wait for RTL register updates
        #1ps;

        if (rst_n) begin

            if (rd_valid !== expected_read)
                $fatal(1, "READ VALID MISMATCH");

            if (expected_read &&
                rd_data !== expected_data)
                $fatal(1,
                    "DATA MISMATCH: Expected=%h Actual=%h",
                    expected_data, rd_data
                );

        end

    end

    // Randomized write stimulus
    task automatic random_writer;

        repeat (num_cycles) begin

            @(negedge wr_clk);

            // 75 percent write request probability
            wr_en = ($urandom_range(99, 0) < 75);

            wr_data = $urandom;

        end

        @(negedge wr_clk);
        wr_en = 0;

    endtask

    // Randomized read stimulus
    task automatic random_reader;

        repeat (num_cycles) begin

            @(negedge rd_clk);

            // 65 percent read request probability
            rd_en = ($urandom_range(99, 0) < 65);

        end

        @(negedge rd_clk);
        rd_en = 0;

    endtask

    // Main verification process
    initial begin

        wait(config_done);

        $display("==============================");
        $display("RANDOMIZED FIFO VERIFICATION");
        $display("==============================");

        $display("Write half-period = %0d ps",
                 wr_half_ps);

        $display("Read half-period = %0d ps",
                 rd_half_ps);

        $display("Random cycles = %0d",
                 num_cycles);

        $dumpfile("sim/async_fifo_random.vcd");
        $dumpvars(0, tb_async_fifo_random);

        // Reset
        rst_n = 0;

        repeat (4) @(negedge wr_clk);

        rst_n = 1;

        // Allow both reset synchronizers
        // to complete their operation
        repeat (5) @(negedge wr_clk);
        repeat (5) @(negedge rd_clk);

        if (empty !== 1'b1 ||
            full !== 1'b0 ||
            wr_ready !== 1'b1 ||
            rd_ready !== 1'b0)
            $fatal(1, "RESET TEST FAILED");

        $display("[PASS] Reset verification");

        // Concurrent randomized stimulus
        fork

            random_writer();

            random_reader();

        join

        // Allow pointer synchronization
        repeat (5) @(negedge rd_clk);

        // Drain all remaining data
        @(negedge rd_clk);
        rd_en = 1;

        repeat (DEPTH + 8)
            @(negedge rd_clk);

        rd_en = 0;

        // Final checks
        if (model.size() != 0)
            $fatal(1, "REFERENCE QUEUE NOT EMPTY");

        if (empty !== 1'b1)
            $fatal(1, "FIFO NOT EMPTY");

        if (accepted_writes != accepted_reads)
            $fatal(1, "TRANSACTION COUNT MISMATCH");

        if (accepted_writes == 0)
            $fatal(1, "NO TRANSACTIONS VERIFIED");

        $display("==============================");
        $display("RANDOMIZED TEST PASSED");
        $display("Accepted writes = %0d",
                 accepted_writes);
        $display("Accepted reads  = %0d",
                 accepted_reads);
        $display("Blocked writes  = %0d",
                 blocked_writes);
        $display("Blocked reads   = %0d",
                 blocked_reads);
        $display("Peak occupancy  = %0d",
                 max_occupancy);
        $display("Remaining words = %0d",
                 model.size());
        $display("==============================");

        $finish;

    end

    // Simulation timeout: 100 microseconds
    initial begin
        #100000000;
        $fatal(1, "SIMULATION TIMEOUT");
    end

endmodule

