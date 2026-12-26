`timescale 1ns/1ps

package fifo_reset_test_pkg;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    `include "uvm_macros.svh"


    // ==========================================
    // DIRECTED WRITE SEQUENCE FOR RESET TEST
    // ==========================================

    class fifo_reset_wr_seq extends
        uvm_sequence #(fifo_wr_item);

        `uvm_object_utils(fifo_reset_wr_seq)

        int num_cycles = 8;

        bit [FIFO_DATA_WIDTH-1:0] start_data = 8'h10;


        function new(
            string name = "fifo_reset_wr_seq"
        );

            super.new(name);

        endfunction


        virtual task body();

            fifo_wr_item tr;

            for (int i = 0; i < num_cycles; i++) begin

                tr =
                    fifo_wr_item::type_id::create(
                        "tr"
                    );

                start_item(tr);

                tr.en   = 1'b1;
                tr.data = start_data + i;

                finish_item(tr);

            end

        endtask

    endclass


    // ==========================================
    // RESET VERIFICATION TEST
    // ==========================================

    class fifo_reset_test extends uvm_test;

        `uvm_component_utils(fifo_reset_test)

        fifo_env env;

        fifo_env_cfg cfg;

        virtual fifo_if #(FIFO_DATA_WIDTH) vif;


        // Constructor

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


            if (!uvm_config_db#(
                virtual fifo_if #(FIFO_DATA_WIDTH)
            )::get(this, "", "vif", vif))

                `uvm_fatal("NOVIF",
                    "Virtual interface not found")


            cfg =
                fifo_env_cfg::type_id::create("cfg");

            cfg.depth   = 16;
            cfg.wr_mode = UVM_ACTIVE;
            cfg.rd_mode = UVM_ACTIVE;


            uvm_config_db#(fifo_env_cfg)::set(
                this, "env", "cfg", cfg
            );


            env = fifo_env::type_id::create(
                "env", this
            );

        endfunction


        // ======================================
        // REUSABLE WRITE TASK
        // ======================================

        task write_words(
            int count,
            bit [FIFO_DATA_WIDTH-1:0] data
        );

            fifo_reset_wr_seq seq;

            seq =
                fifo_reset_wr_seq::type_id::create(
                    "wr_seq"
                );

            seq.num_cycles = count;
            seq.start_data = data;

            seq.start(env.wr_agent.sqr);

        endtask


        // ======================================
        // REUSABLE READ TASK
        // ======================================

        task read_words(int count);

            fifo_vseq_drain seq;

            seq =
                fifo_vseq_drain::type_id::create(
                    "rd_seq"
                );

            seq.num_cycles = count;

            seq.start(env.rd_agent.sqr);

        endtask


        // ======================================
        // RUN PHASE
        // ======================================

        virtual task run_phase(uvm_phase phase);

            uvm_report_server srv;

            phase.raise_objection(this);


            `uvm_info("RESET_TEST",
                "Mid-operation reset test started",
                UVM_NONE)


            // Wait for initial reset completion

            wait (vif.rst_n === 1'b1);

            repeat (4) @(vif.wr_mon_cb);

            repeat (4) @(vif.rd_mon_cb);


            // ==================================
            // TC01: WRITE DATA BEFORE RESET
            // ==================================

            // Write 10, 11, ..., 17

            write_words(8, 8'h10);

            repeat (4) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            if (env.sb.accepted_writes != 8)
                `uvm_fatal("PRE_RESET",
                    "Expected 8 accepted writes")


            if (env.sb.expected_q.size() != 8)
                `uvm_fatal("PRE_RESET",
                    "Expected 8 pending FIFO words")


            if (vif.rd_mon_cb.empty !== 1'b0)
                `uvm_fatal("PRE_RESET",
                    "FIFO should not be empty")


            `uvm_info("PRE_RESET_PASS",
                "Eight pending FIFO words verified",
                UVM_NONE)


            // ==================================
            // TC02: ASSERT MID-OPERATION RESET
            // ==================================

            // Assert away from clock edges

            #1ns;

            vif.rst_n = 1'b0;


            `uvm_info("MID_RESET",
                "Reset asserted with pending FIFO data",
                UVM_NONE)


            // Hold reset across both clock domains

            #80ns;

            env.sb.flush_pending();


            // ==================================
            // TC03: VERIFY RESET BEHAVIOUR
            // ==================================

            if (vif.empty !== 1'b1)
                `uvm_fatal("RESET_EMPTY",
                    "Empty flag incorrect during reset")


            if (vif.full !== 1'b0)
                `uvm_fatal("RESET_FULL",
                    "Full flag incorrect during reset")


            if (vif.wr_ready !== 1'b0 ||
                vif.rd_ready !== 1'b0)

                `uvm_fatal("RESET_READY",
                    "Ready asserted during reset")


            if (env.sb.expected_q.size() != 0)
                `uvm_fatal("RESET_QUEUE",
                    "Scoreboard queue not flushed")


            if (env.sb.reset_discarded != 8)
                `uvm_fatal("RESET_ACCOUNTING",
                    "Expected 8 discarded words")


            `uvm_info("RESET_FLUSH_PASS",
                "All pending FIFO words discarded",
                UVM_NONE)


            // ==================================
            // TC04: RELEASE RESET
            // ==================================

            vif.rst_n = 1'b1;

            repeat (4) @(vif.wr_mon_cb);

            repeat (4) @(vif.rd_mon_cb);

            #1ps;


            if (vif.wr_mon_cb.wr_ready !== 1'b1)
                `uvm_fatal("RECOVERY",
                    "Write domain did not recover")


            if (vif.rd_mon_cb.empty !== 1'b1)
                `uvm_fatal("RECOVERY",
                    "FIFO not empty after reset")


            if (vif.rd_mon_cb.rd_ready !== 1'b0)
                `uvm_fatal("RECOVERY",
                    "Read ready asserted on empty FIFO")


            `uvm_info("RESET_RECOVERY_PASS",
                "Both clock domains recovered",
                UVM_NONE)


            // ==================================
            // TC05: READ ATTEMPTS AFTER RESET
            // ==================================

            read_words(4);

            repeat (2) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            if (env.sb.accepted_reads != 0)
                `uvm_fatal("STALE_DATA",
                    "Read accepted from empty FIFO")


            if (env.sb.blocked_reads != 4)
                `uvm_fatal("UNDERFLOW",
                    "Expected 4 blocked reads")


            `uvm_info("POST_RESET_UNDERFLOW_PASS",
                "No stale data available after reset",
                UVM_NONE)


            // ==================================
            // TC06: WRITE NEW DATA
            // ==================================

            // Write 80, 81, ..., 87

            write_words(8, 8'h80);

            repeat (4) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            if (env.sb.expected_q.size() != 8)
                `uvm_fatal("POST_RESET",
                    "Expected 8 new FIFO words")


            `uvm_info("POST_RESET_WRITE_PASS",
                "Eight new words accepted",
                UVM_NONE)


            // ==================================
            // TC07: READ AND VERIFY NEW DATA
            // ==================================

            read_words(12);

            repeat (3) @(vif.rd_mon_cb);

            #1ps;

            env.sb.flush_pending();


            // ==================================
            // TC08: FINAL ACCOUNTING
            // ==================================

            if (env.sb.accepted_writes != 16)
                `uvm_fatal("WR_COUNT",
                    "Expected 16 total writes")


            if (env.sb.accepted_reads != 8)
                `uvm_fatal("RD_COUNT",
                    "Expected 8 accepted reads")


            if (env.sb.matched_reads != 8)
                `uvm_fatal("DATA",
                    "Post-reset data mismatch")


            if (env.sb.reset_discarded != 8)
                `uvm_fatal("DISCARDED",
                    "Incorrect reset discard count")


            if (env.sb.blocked_writes != 0)
                `uvm_fatal("WR_BLOCKED",
                    "Unexpected blocked writes")


            if (env.sb.blocked_reads != 8)
                `uvm_fatal("RD_BLOCKED",
                    "Expected 8 blocked reads")


            if (env.sb.expected_q.size() != 0)
                `uvm_fatal("QUEUE",
                    "Scoreboard queue not empty")


            if (vif.rd_mon_cb.empty !== 1'b1)
                `uvm_fatal("EMPTY",
                    "FIFO not empty at test completion")


            if (env.sb.accepted_writes !=
                env.sb.accepted_reads +
                env.sb.reset_discarded)

                `uvm_fatal("ACCOUNTING",
                    "Reset transaction accounting failed")


            srv = uvm_report_server::get_server();

            if (srv.get_severity_count(UVM_ERROR) != 0)

                `uvm_fatal("ERROR",
                    "UVM errors detected")


            `uvm_info("RESET_PASS",
                "UVM MID-OPERATION RESET TEST PASSED",
                UVM_NONE)


            phase.drop_objection(this);

        endtask

    endclass

endpackage


// ==============================================
// TOP-LEVEL TESTBENCH
// ==============================================

module tb_fifo_uvm_reset;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_reset_test_pkg::*;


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

        run_test("fifo_reset_test");

    end


    initial begin

        #10000;

        $fatal(1, "UVM reset test timeout");

    end

endmodule
