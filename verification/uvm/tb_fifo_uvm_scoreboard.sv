`timescale 1ns/1ps

package fifo_scoreboard_test_pkg;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_driver_test_pkg::*;

    `include "uvm_macros.svh"


    // =========================================
    // FIFO drain sequence
    // =========================================

    class fifo_drain_sequence
        extends uvm_sequence #(fifo_rd_item);

        `uvm_object_utils(fifo_drain_sequence)

        function new(string name = "fifo_drain_sequence");
            super.new(name);
        endfunction

        task body();

            fifo_rd_item tr;

            repeat (32) begin

                tr = fifo_rd_item::type_id::create("tr");

                start_item(tr);

                tr.en = 1'b1;

                finish_item(tr);

            end

        endtask

    endclass


    // =========================================
    // Scoreboard integration test
    // =========================================

    class fifo_scoreboard_test extends fifo_driver_test;

        `uvm_component_utils(fifo_scoreboard_test)

        fifo_wr_monitor wr_mon;
        fifo_rd_monitor rd_mon;

        fifo_scoreboard sb;


        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction


        function void build_phase(uvm_phase phase);

            // Create inherited drivers and sequencers
            super.build_phase(phase);

            wr_mon = fifo_wr_monitor::type_id::create(
                "wr_mon", this
            );

            rd_mon = fifo_rd_monitor::type_id::create(
                "rd_mon", this
            );

            sb = fifo_scoreboard::type_id::create(
                "sb", this
            );

            sb.depth = 16;

        endfunction


        function void connect_phase(uvm_phase phase);

            // Retain driver-sequencer connections
            super.connect_phase(phase);

            // Connect monitors to scoreboard
            wr_mon.ap.connect(sb.wr_imp);

            rd_mon.ap.connect(sb.rd_imp);

        endfunction


        task run_phase(uvm_phase phase);

            fifo_drain_sequence drain_seq;

            uvm_report_server report_server;

            phase.raise_objection(this);


            // Execute original randomized integration test
            super.run_phase(phase);


            // Drain remaining FIFO contents
            drain_seq =
                fifo_drain_sequence::type_id::create(
                    "drain_seq"
                );

            `uvm_info("DRAIN",
                      "Starting FIFO drain sequence",
                      UVM_LOW)

            drain_seq.start(rd_sqr);


            // Wait for final monitor observations
            repeat (3) @(vif.rd_mon_cb);

            #1ps;

            sb.flush_pending();


            // Compare independent monitor and driver counts
            if (sb.accepted_writes != wr_drv.accepted)
                `uvm_fatal("WR_COUNT",
                           "Driver/scoreboard write mismatch")

            if (sb.accepted_reads != rd_drv.accepted)
                `uvm_fatal("RD_COUNT",
                           "Driver/scoreboard read mismatch")

            if (sb.blocked_writes != wr_drv.blocked)
                `uvm_fatal("WR_BLOCK",
                           "Blocked write count mismatch")

            if (sb.blocked_reads != rd_drv.blocked)
                `uvm_fatal("RD_BLOCK",
                           "Blocked read count mismatch")


            // Validate FIFO data integrity
            if (sb.matched_reads != sb.accepted_reads)
                `uvm_fatal("DATA",
                           "Not all read data matched")


            // Verify complete drain
            if (sb.expected_q.size() != 0)
                `uvm_fatal("DRAIN",
                           "Reference FIFO is not empty")

            if (vif.rd_mon_cb.empty !== 1'b1)
                `uvm_fatal("EMPTY",
                           "DUT FIFO is not empty")


            // Avoid reporting PASS after verification errors
            report_server = uvm_report_server::get_server();

            if (report_server.get_severity_count(UVM_ERROR) != 0)
                `uvm_fatal("SCOREBOARD",
                           "Verification errors detected")


            `uvm_info("E2E_PASS",
                      "UVM FIFO DATA INTEGRITY TEST PASSED",
                      UVM_LOW)

            phase.drop_objection(this);

        endtask

    endclass

endpackage



module tb_fifo_uvm_scoreboard;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_scoreboard_test_pkg::*;

    logic wr_clk = 0;
    logic rd_clk = 0;

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    fifo_if #(FIFO_DATA_WIDTH) vif(wr_clk, rd_clk);

    async_fifo #(
        .DATA_WIDTH(FIFO_DATA_WIDTH),
        .ADDR_WIDTH(4)
    ) dut (
        .rst_n(vif.rst_n),

        .wr_clk(wr_clk),
        .wr_en(vif.wr_en),
        .wr_data(vif.wr_data),
        .full(vif.full),
        .wr_ready(vif.wr_ready),

        .rd_clk(rd_clk),
        .rd_en(vif.rd_en),
        .rd_data(vif.rd_data),
        .rd_valid(vif.rd_valid),
        .empty(vif.empty),
        .rd_ready(vif.rd_ready)
    );


    // Reset generation
    initial begin

        vif.rst_n   = 0;
        vif.wr_en   = 0;
        vif.wr_data = 0;
        vif.rd_en   = 0;

        #40;

        vif.rst_n = 1;

    end


    initial begin

        uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::set(null, "uvm_test_top*", "vif", vif);

        run_test("fifo_scoreboard_test");

    end


    initial begin

        #10000;
        $fatal(1, "Scoreboard test timeout");

    end

endmodule
