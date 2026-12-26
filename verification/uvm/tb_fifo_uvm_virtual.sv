`timescale 1ns/1ps

package fifo_virtual_test_pkg;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    `include "uvm_macros.svh"


    // ==========================================
    // VIRTUAL SEQUENCE INTEGRATION TEST
    // ==========================================

    class fifo_virtual_test extends uvm_test;

        `uvm_component_utils(fifo_virtual_test)


        fifo_env env;
        fifo_env_cfg cfg;

        virtual fifo_if #(FIFO_DATA_WIDTH) vif;


        // ======================================
        // CONSTRUCTOR
        // ======================================

        function new(
            string name,
            uvm_component parent
        );

            super.new(name, parent);

        endfunction


        // ======================================
        // BUILD PHASE
        // ======================================

        virtual function void build_phase(
            uvm_phase phase
        );

            super.build_phase(phase);


            // Retrieve virtual interface

            if (!uvm_config_db#(
                virtual fifo_if #(FIFO_DATA_WIDTH)
            )::get(this, "", "vif", vif))

                `uvm_fatal("NOVIF",
                    "Virtual interface not found")


            // Create environment configuration

            cfg =
                fifo_env_cfg::type_id::create("cfg");

            cfg.depth   = 16;
            cfg.wr_mode = UVM_ACTIVE;
            cfg.rd_mode = UVM_ACTIVE;


            // Pass configuration to environment

            uvm_config_db#(fifo_env_cfg)::set(
                this,
                "env",
                "cfg",
                cfg
            );


            // Create complete environment

            env = fifo_env::type_id::create(
                "env", this
            );

        endfunction


        // ======================================
        // END OF ELABORATION PHASE
        // ======================================

        virtual function void end_of_elaboration_phase(
            uvm_phase phase
        );

            super.end_of_elaboration_phase(phase);

            uvm_top.print_topology();

        endfunction


        // ======================================
        // RUN PHASE
        // ======================================

        virtual task run_phase(uvm_phase phase);

            fifo_random_vseq vseq;

            uvm_report_server srv;

            phase.raise_objection(this);


            `uvm_info("VIRTUAL_TEST",
                "Virtual sequence integration test started",
                UVM_LOW)


            // Wait for reset completion

            wait (vif.rst_n === 1'b1);

            repeat (4) @(vif.wr_mon_cb);

            repeat (4) @(vif.rd_mon_cb);


            // Check virtual sequencer

            if (env.vseqr == null)

                `uvm_fatal("NOVSEQR",
                    "Virtual sequencer not available")


            // Create virtual sequence

            vseq =
                fifo_random_vseq::type_id::create(
                    "vseq"
                );


            // Configure sequence lengths

            vseq.num_wr_cycles = 100;
            vseq.num_rd_cycles = 100;
            vseq.drain_cycles  = 32;


            // Start virtual sequence

            vseq.start(env.vseqr);


            // Wait for final monitor samples

            repeat (3) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            // ==================================
            // TRANSACTION COUNT VERIFICATION
            // ==================================

            if (env.wr_agent.drv.completed != 100)

                `uvm_fatal("WR_COUNT",
                    "Incorrect write transaction count")


            if (env.rd_agent.drv.completed != 132)

                `uvm_fatal("RD_COUNT",
                    "Incorrect read transaction count")


            // ==================================
            // DRIVER AND MONITOR CONSISTENCY
            // ==================================

            if (env.sb.accepted_writes !=
                env.wr_agent.drv.accepted)

                `uvm_fatal("WR_COUNT",
                    "Write driver/monitor mismatch")


            if (env.sb.accepted_reads !=
                env.rd_agent.drv.accepted)

                `uvm_fatal("RD_COUNT",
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
            // SCOREBOARD VERIFICATION
            // ==================================

            if (env.sb.accepted_writes !=
                env.sb.accepted_reads)

                `uvm_fatal("ACCOUNTING",
                    "Write/read transaction mismatch")


            if (env.sb.matched_reads !=
                env.sb.accepted_reads)

                `uvm_fatal("DATA",
                    "FIFO data integrity failed")


            if (env.sb.expected_q.size() != 0)

                `uvm_fatal("QUEUE",
                    "Reference queue is not empty")


            if (vif.rd_mon_cb.empty !== 1'b1)

                `uvm_fatal("EMPTY",
                    "DUT FIFO is not empty")


            // ==================================
            // FINAL DRIVER SUMMARY
            // ==================================

            `uvm_info("WR_SUMMARY",
                $sformatf(
                    "Completed=%0d Accepted=%0d Blocked=%0d Idle=%0d",
                    env.wr_agent.drv.completed,
                    env.wr_agent.drv.accepted,
                    env.wr_agent.drv.blocked,
                    env.wr_agent.drv.idle
                ),
                UVM_NONE)


            `uvm_info("RD_SUMMARY",
                $sformatf(
                    "Completed=%0d Accepted=%0d Blocked=%0d Idle=%0d",
                    env.rd_agent.drv.completed,
                    env.rd_agent.drv.accepted,
                    env.rd_agent.drv.blocked,
                    env.rd_agent.drv.idle
                ),
                UVM_NONE)


            // Check reported errors

            srv = uvm_report_server::get_server();

            if (srv.get_severity_count(UVM_ERROR) != 0)

                `uvm_fatal("ERROR",
                    "UVM errors detected")


            `uvm_info("VIRTUAL_PASS",
                "UVM VIRTUAL SEQUENCE INTEGRATION TEST PASSED",
                UVM_NONE)


            phase.drop_objection(this);

        endtask

    endclass

endpackage


// ==============================================
// TOP-LEVEL TESTBENCH
// ==============================================

module tb_fifo_uvm_virtual;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_virtual_test_pkg::*;


    // Independent write and read clocks

    logic wr_clk = 0;
    logic rd_clk = 0;

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;


    // FIFO interface

    fifo_if #(FIFO_DATA_WIDTH) vif(
        wr_clk,
        rd_clk
    );


    // Device under test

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
        vif.rd_en   = 0;
        vif.wr_data = 0;

        #40;

        vif.rst_n = 1;

    end


    // Start UVM test

    initial begin

        uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::set(

            null,
            "uvm_test_top*",
            "vif",
            vif

        );

        run_test("fifo_virtual_test");

    end


    // Simulation timeout protection

    initial begin

        #10000;

        $fatal(1, "UVM virtual test timeout");

    end

endmodule
