`timescale 1ps/1ps

package fifo_regression_test_pkg;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_virtual_test_pkg::*;

    `include "uvm_macros.svh"


    // ==========================================
    // PARAMETERIZED REGRESSION TEST
    // ==========================================

    class fifo_regression_test extends
        fifo_virtual_test;

        `uvm_component_utils(fifo_regression_test)


        int cycles = 1000;


        function new(
            string name,
            uvm_component parent
        );

            super.new(name, parent);

        endfunction


        // ======================================
        // RUN PHASE
        // ======================================

        virtual task run_phase(uvm_phase phase);

            fifo_random_vseq vseq;

            uvm_report_server srv;

            phase.raise_objection(this);


            // Read runtime configuration

            if (!$value$plusargs(
                "CYCLES=%d", cycles
            ))

                cycles = 1000;


            if (cycles <= 0)
                `uvm_fatal("CONFIG",
                    "Invalid number of cycles")


            `uvm_info("REG_CONFIG",
                $sformatf(
                    "Random cycles per sequence = %0d",
                    cycles
                ),
                UVM_NONE)


            // Wait for initial reset

            wait (vif.rst_n === 1'b1);

            repeat (4) @(vif.wr_mon_cb);

            repeat (4) @(vif.rd_mon_cb);


            // Create virtual sequence

            vseq =
                fifo_random_vseq::type_id::create(
                    "vseq"
                );


            // Configure random traffic

            vseq.num_wr_cycles = cycles;

            vseq.num_rd_cycles = cycles;

            vseq.drain_cycles = 32;


            // Execute virtual sequence

            vseq.start(env.vseqr);


            // Process final monitor transactions

            repeat (3) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            // ==================================
            // DRIVER COMPLETION CHECKS
            // ==================================

            if (env.wr_agent.drv.completed != cycles)

                `uvm_fatal("WR_COUNT",
                    "Incorrect write sequence count")


            if (env.rd_agent.drv.completed !=
                cycles + 32)

                `uvm_fatal("RD_COUNT",
                    "Incorrect read sequence count")


            // ==================================
            // MONITOR CONSISTENCY CHECKS
            // ==================================

            if (env.sb.accepted_writes !=
                env.wr_agent.drv.accepted)

                `uvm_fatal("WR_MONITOR",
                    "Write driver/monitor mismatch")


            if (env.sb.accepted_reads !=
                env.rd_agent.drv.accepted)

                `uvm_fatal("RD_MONITOR",
                    "Read driver/monitor mismatch")


            if (env.sb.blocked_writes !=
                env.wr_agent.drv.blocked)

                `uvm_fatal("WR_BLOCKED",
                    "Blocked write count mismatch")


            if (env.sb.blocked_reads !=
                env.rd_agent.drv.blocked)

                `uvm_fatal("RD_BLOCKED",
                    "Blocked read count mismatch")


            // ==================================
            // SCOREBOARD CHECKS
            // ==================================

            if (env.sb.accepted_writes !=
                env.sb.accepted_reads)

                `uvm_fatal("ACCOUNTING",
                    "Accepted writes and reads differ")


            if (env.sb.matched_reads !=
                env.sb.accepted_reads)

                `uvm_fatal("DATA",
                    "Data mismatch detected")


            if (env.sb.accepted_writes == 0)

                `uvm_fatal("NO_TRAFFIC",
                    "No accepted FIFO transactions")


            if (env.sb.reset_discarded != 0)

                `uvm_fatal("RESET",
                    "Unexpected reset discard")


            if (env.sb.expected_q.size() != 0)

                `uvm_fatal("QUEUE",
                    "Scoreboard queue not empty")


            if (vif.rd_mon_cb.empty !== 1'b1)

                `uvm_fatal("EMPTY",
                    "DUT FIFO not empty")


            // ==================================
            // FINAL ERROR CHECK
            // ==================================

            srv = uvm_report_server::get_server();

            if (srv.get_severity_count(UVM_ERROR) != 0)

                `uvm_fatal("ERROR",
                    "UVM errors detected")


            `uvm_info("REG_PASS",
                "UVM RANDOM REGRESSION TEST PASSED",
                UVM_NONE)


            phase.drop_objection(this);

        endtask

    endclass

endpackage


// ==============================================
// PARAMETERIZED TOP-LEVEL TESTBENCH
// ==============================================

module tb_fifo_uvm_regression;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_regression_test_pkg::*;


    // Independent clocks

    logic wr_clk = 0;
    logic rd_clk = 0;


    // Runtime timing configuration

    int wr_half_ps = 5000;

    int rd_half_ps = 7000;

    int rd_phase_ps = 0;


    // ==========================================
    // WRITE CLOCK
    // ==========================================

    initial begin

        if (!$value$plusargs(
            "WR_HALF_PS=%d", wr_half_ps
        ))

            wr_half_ps = 5000;


        if (wr_half_ps <= 0)

            $fatal(1,
                "Invalid write clock half-period");


        $display(
            "Write half-period = %0d ps",
            wr_half_ps
        );


        forever

            #(wr_half_ps * 1ps)

            wr_clk = ~wr_clk;

    end


    // ==========================================
    // READ CLOCK
    // ==========================================

    initial begin

        if (!$value$plusargs(
            "RD_HALF_PS=%d", rd_half_ps
        ))

            rd_half_ps = 7000;


        if (!$value$plusargs(
            "RD_PHASE_PS=%d", rd_phase_ps
        ))

            rd_phase_ps = 0;


        if (rd_half_ps <= 0 ||
            rd_phase_ps < 0)

            $fatal(1,
                "Invalid read clock configuration");


        $display(
            "Read half-period = %0d ps",
            rd_half_ps
        );

        $display(
            "Read phase offset = %0d ps",
            rd_phase_ps
        );


        #(rd_phase_ps * 1ps);


        forever

            #(rd_half_ps * 1ps)

            rd_clk = ~rd_clk;

    end


    // ==========================================
    // FIFO INTERFACE
    // ==========================================

    fifo_if #(FIFO_DATA_WIDTH) vif(
        wr_clk,
        rd_clk
    );


    // ==========================================
    // DEVICE UNDER TEST
    // ==========================================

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




    // ==========================================
    // INITIAL RESET
    // ==========================================

    initial begin

        vif.rst_n   = 0;
        vif.wr_en   = 0;
        vif.rd_en   = 0;
        vif.wr_data = 0;


        // Release away from clock edges
        // for the planned zero-phase clock pairs

        #40001ps;

        vif.rst_n = 1;

    end


    // ==========================================
    // START UVM
    // ==========================================

    initial begin

        uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::set(
            null,
            "uvm_test_top*",
            "vif",
            vif
        );

        run_test("fifo_regression_test");

    end


    // ==========================================
    // WATCHDOG TIMEOUT
    // ==========================================

    initial begin

        #100000ns;

        $fatal(1, "UVM regression timeout");

    end

endmodule
