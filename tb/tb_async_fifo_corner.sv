
`timescale 1ps/1ps

module tb_async_fifo_corner;

    localparam DATA_WIDTH = 8;
    localparam ADDR_WIDTH = 4;
    localparam DEPTH = 2**ADDR_WIDTH;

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

    // Deliberately allow coincident rising edges
    always #5000 wr_clk = ~wr_clk;
    always #7000 rd_clk = ~rd_clk;

    logic [DATA_WIDTH-1:0] model[$];

    integer accepted_writes = 0;
    integer accepted_reads = 0;
    integer reset_drops = 0;

    integer coincident_edges = 0;
    integer simultaneous_accepts = 0;

    integer before_flush;

    // Sampled transactions
    time wr_edge_time = 0;
    time rd_edge_time = 0;

    bit wr_sampled = 0;
    bit rd_sampled = 0;

    logic [DATA_WIDTH-1:0] sampled_wr_data;

    // DUT
    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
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

    // Capture the write-clock transaction
    always @(posedge wr_clk) begin

        wr_edge_time = $time;

        wr_sampled =
            rst_n && wr_en && wr_ready;

        sampled_wr_data = wr_data;

    end

    // Capture the read-clock transaction
    always @(posedge rd_clk) begin

        rd_edge_time = $time;

        rd_sampled =
            rst_n && rd_en && rd_ready;

    end

    // Centralized, race-safe scoreboard
    always @(posedge wr_clk or
             posedge rd_clk or
             negedge rst_n)
    begin : scoreboard

        time stamp;

        bit w_fire;
        bit r_fire;

        integer previous_count;

        logic [DATA_WIDTH-1:0] expected_data;

        stamp = $time;

        // Both monitors and RTL updates
        // complete before comparison.
        #1ps;

        if (!rst_n) begin

            reset_drops =
                reset_drops + model.size();

            model.delete();

        end

        else begin

            w_fire =
                (wr_edge_time == stamp) &&
                wr_sampled;

            r_fire =
                (rd_edge_time == stamp) &&
                rd_sampled;

            previous_count = model.size();

            // Count coincident clock edges
            if ((wr_edge_time == stamp) &&
                (rd_edge_time == stamp))
                coincident_edges++;

            if (w_fire && r_fire)
                simultaneous_accepts++;

            // Check pre-transaction occupancy
            if (w_fire &&
                previous_count >= DEPTH)
                $fatal(1, "ILLEGAL OVERFLOW");

            if (r_fire &&
                previous_count == 0)
                $fatal(1, "ILLEGAL UNDERFLOW");

            // Process read before write
            // for coincident accepted events.
            if (r_fire) begin

                expected_data = model.pop_front();

                accepted_reads++;

                if (rd_data !== expected_data)
                    $fatal(1,
                        "DATA MISMATCH: Expected=%h Actual=%h",
                        expected_data, rd_data
                    );

            end

            if (w_fire) begin

                model.push_back(sampled_wr_data);

                accepted_writes++;

            end

            // Check registered read-valid
            if (rd_edge_time == stamp) begin

                if (rd_valid !== r_fire)
                    $fatal(1, "READ VALID MISMATCH");

            end

        end

    end


    // Write stimulus task
    task automatic write_burst(
        integer n,
        integer base
    );

        for (int i = 0; i < n; i++) begin

            @(negedge wr_clk);

            wr_en = 1;
            wr_data = base + i;

        end

        @(negedge wr_clk);
        wr_en = 0;

    endtask


    // Read stimulus task
    task automatic read_burst(integer n);

        repeat (n) begin

            @(negedge rd_clk);
            rd_en = 1;

        end

        @(negedge rd_clk);
        rd_en = 0;

    endtask


    initial begin

        $dumpfile("sim/async_fifo_corner.vcd");
        $dumpvars(0, tb_async_fifo_corner);

        $display("==============================");
        $display("ADVANCED CORNER CASE TEST");
        $display("==============================");

        // Initial reset
        repeat (4) @(negedge wr_clk);
        rst_n = 1;

        repeat (5) @(negedge wr_clk);
        repeat (5) @(negedge rd_clk);

        // Fill with unread data
        write_burst(8, 8'h20);

        if (model.size() != 8)
            $fatal(1, "PRE-RESET FILL FAILED");

        // Keep both interfaces active
        fork

            begin

                @(negedge wr_clk);
                wr_en = 1;
                wr_data = 8'hA5;

            end

            begin

                @(negedge rd_clk);
                rd_en = 1;

            end

        join

        // Assert reset away from rising edges
        #2000;

        before_flush = model.size();

        if (before_flush == 0)
            $fatal(1, "NO DATA TO FLUSH");

        rst_n = 0;

        #1000;

        if (model.size() != 0 ||
            reset_drops != before_flush ||
            wr_ready !== 1'b0 ||
            rd_ready !== 1'b0 ||
            rd_valid !== 1'b0)
            $fatal(1, "ACTIVE RESET FAILED");

        $display("[PASS] Reset with pending data");

        // Release reset with requests inactive
        #31000;

        wr_en = 0;
        rd_en = 0;
        rst_n = 1;

        repeat (5) @(negedge wr_clk);
        repeat (5) @(negedge rd_clk);

        if (empty !== 1'b1 ||
            full !== 1'b0 ||
            wr_ready !== 1'b1)
            $fatal(1, "RESET RECOVERY FAILED");

        $display("[PASS] Reset recovery");

        // Concurrent post-reset traffic
        fork

            write_burst(64, 8'h80);

            read_burst(80);

        join

        // Drain remaining data
        repeat (5) @(negedge rd_clk);

        read_burst(DEPTH + 8);

        if (model.size() != 0 ||
            empty !== 1'b1)
            $fatal(1, "FINAL DRAIN FAILED");

        if (coincident_edges == 0 ||
            simultaneous_accepts == 0)
            $fatal(1, "COINCIDENT TEST NOT EXERCISED");

        $display("[PASS] Coincident clock edges");
        $display("[PASS] Simultaneous accepted operations");

        // Account for intentionally flushed words
        if (accepted_writes !=
            accepted_reads + reset_drops)
            $fatal(1, "ACCOUNTING MISMATCH");

        $display("[PASS] Final transaction accounting");

        $display("==============================");
        $display("ADVANCED CORNER TEST PASSED");
        $display("Accepted writes = %0d",
                 accepted_writes);
        $display("Accepted reads = %0d",
                 accepted_reads);
        $display("Reset discarded words = %0d",
                 reset_drops);
        $display("Coincident edges = %0d",
                 coincident_edges);
        $display("Simultaneous accepts = %0d",
                 simultaneous_accepts);
        $display("==============================");

        $finish;

    end

    // Simulation timeout
    initial begin

        #100000000;
        $fatal(1, "SIMULATION TIMEOUT");

    end

endmodule

