`timescale 1ns/1ps

package fifo_env_test_pkg;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    `include "uvm_macros.svh"

    // ==========================================
    // FIFO drain sequence
    // ==========================================

    class fifo_rd_drain_sequence
        extends uvm_sequence #(fifo_rd_item);

        `uvm_object_utils(fifo_rd_drain_sequence)

        int num_cycles = 32;

        function new(
            string name = "fifo_rd_drain_sequence"
        );
            super.new(name);
        endfunction

        virtual task body();

            fifo_rd_item tr;

            repeat (num_cycles) begin

                tr = fifo_rd_item::type_id::create("tr");

                start_item(tr);

                tr.en = 1'b1;

                finish_item(tr);

            end

        endtask

    endclass


    // ==========================================
    // Environment integration test
    // ==========================================

    class fifo_env_test extends uvm_test;

        `uvm_component_utils(fifo_env_test)

        fifo_env env;
        fifo_env_cfg cfg;

        virtual fifo_if #(FIFO_DATA_WIDTH) vif;

        function new(
            string name,
            uvm_component parent
        );
            super.new(name, parent);
        endfunction


        // Build environment

        virtual function void build_phase(
            uvm_phase phase
        );

            super.build_phase(phase);

            if (!uvm_config_db#(
                virtual fifo_if #(FIFO_DATA_WIDTH)
            )::get(this, "", "vif", vif))

                `uvm_fatal("NOVIF",
                    "Virtual interface not found")

            cfg = fifo_env_cfg::type_id::create("cfg");

            cfg.depth = 16;
            cfg.wr_mode = UVM_ACTIVE;
            cfg.rd_mode = UVM_ACTIVE;

            uvm_config_db#(fifo_env_cfg)::set(
                this, "env", "cfg", cfg
            );

            env = fifo_env::type_id::create(
                "env", this
            );

        endfunction


        // Display component hierarchy

        virtual function void end_of_elaboration_phase(
            uvm_phase phase
        );

            super.end_of_elaboration_phase(phase);

            uvm_top.print_topology();

        endfunction


        // Execute test

        virtual task run_phase(uvm_phase phase);

            fifo_wr_sequence wr_seq;
            fifo_rd_sequence rd_seq;

            fifo_rd_drain_sequence drain_seq;

            uvm_report_server srv;

            phase.raise_objection(this);

            `uvm_info("ENV_START",
                "UVM environment test started",
                UVM_LOW)

            wait (vif.rst_n === 1'b1);

            repeat (4) @(vif.wr_mon_cb);
            repeat (4) @(vif.rd_mon_cb);


            // Create concurrent sequences

            wr_seq =
                fifo_wr_sequence::type_id::create(
                    "wr_seq"
                );

            rd_seq =
                fifo_rd_sequence::type_id::create(
                    "rd_seq"
                );

            wr_seq.num_cycles = 100;
            rd_seq.num_cycles = 100;


            fork

                wr_seq.start(env.wr_agent.sqr);

                rd_seq.start(env.rd_agent.sqr);

            join


            // Drain remaining FIFO contents

            drain_seq =
                fifo_rd_drain_sequence::type_id::create(
                    "drain_seq"
                );

            drain_seq.num_cycles = 32;

            drain_seq.start(env.rd_agent.sqr);

            repeat (3) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            // =================================
            // Final verification checks
            // =================================

            if (env.wr_agent.drv.completed != 100)
                `uvm_fatal("COUNT",
                    "Incorrect write sequence count")

            if (env.rd_agent.drv.completed != 132)
                `uvm_fatal("COUNT",
                    "Incorrect read sequence count")

            if (env.sb.accepted_writes !=
                env.wr_agent.drv.accepted)
                `uvm_fatal("COUNT",
                    "Write monitor/driver mismatch")

            if (env.sb.accepted_reads !=
                env.rd_agent.drv.accepted)
                `uvm_fatal("COUNT",
                    "Read monitor/driver mismatch")

            if (env.sb.blocked_writes !=
                env.wr_agent.drv.blocked)
                `uvm_fatal("COUNT",
                    "Blocked write count mismatch")

            if (env.sb.blocked_reads !=
                env.rd_agent.drv.blocked)
                `uvm_fatal("COUNT",
                    "Blocked read count mismatch")

            if (env.sb.accepted_writes !=
                env.sb.accepted_reads)
                `uvm_fatal("COUNT",
                    "Write/read count mismatch")

            if (env.sb.matched_reads !=
                env.sb.accepted_reads)
                `uvm_fatal("DATA",
                    "Data integrity check failed")

            if (env.sb.expected_q.size() != 0)
                `uvm_fatal("QUEUE",
                    "Scoreboard queue is not empty")

            if (vif.rd_mon_cb.empty !== 1'b1)
                `uvm_fatal("EMPTY",
                    "DUT FIFO is not empty")

            srv = uvm_report_server::get_server();

            if (srv.get_severity_count(UVM_ERROR) != 0)
                `uvm_fatal("ERROR",
                    "UVM errors detected")


            `uvm_info("ENV_PASS",
                "UVM ENVIRONMENT INTEGRATION TEST PASSED",
                UVM_NONE)

            phase.drop_objection(this);

        endtask

    endclass

endpackage


// ==============================================
// TOP-LEVEL TESTBENCH
// ==============================================

module tb_fifo_uvm_env;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_env_test_pkg::*;

    logic wr_clk = 0;
    logic rd_clk = 0;

    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    fifo_if #(FIFO_DATA_WIDTH) vif(
        wr_clk,
        rd_clk
    );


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


    initial begin

        vif.rst_n   = 0;
        vif.wr_en   = 0;
        vif.rd_en   = 0;
        vif.wr_data = 0;

        #40;

        vif.rst_n = 1;

    end


    initial begin

        uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::set(
            null,
            "uvm_test_top*",
            "vif",
            vif
        );

        run_test("fifo_env_test");

    end


    initial begin

        #10000;

        $fatal(1, "UVM simulation timeout");

    end

endmodule
