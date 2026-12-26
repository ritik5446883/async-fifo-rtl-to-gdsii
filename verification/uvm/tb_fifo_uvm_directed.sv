`timescale 1ns/1ps

package fifo_directed_test_pkg;

import uvm_pkg::*;
import fifo_uvm_pkg::*;

`include "uvm_macros.svh"


// ==============================================
// DIRECTED WRITE SEQUENCE
// ==============================================

class fifo_directed_wr_seq extends
    uvm_sequence #(fifo_wr_item);

    `uvm_object_utils(fifo_directed_wr_seq)

    int num_cycles = 20;

    bit enable = 1;

    bit [FIFO_DATA_WIDTH-1:0] base_data = 8'h20;


    function new(
        string name = "fifo_directed_wr_seq"
    );

        super.new(name);

    endfunction


    virtual task body();

        fifo_wr_item tr;

        for (int i = 0; i < num_cycles; i++) begin

            tr =
                fifo_wr_item::type_id::create("tr");

            start_item(tr);

            tr.en = enable;

            case (i)

                0: tr.data = '0;
                1: tr.data = '1;

                default:
                    tr.data = base_data + i;

            endcase

            finish_item(tr);

        end

    endtask

endclass


// ==============================================
// DIRECTED READ SEQUENCE
// ==============================================

class fifo_directed_rd_seq extends
    uvm_sequence #(fifo_rd_item);

    `uvm_object_utils(fifo_directed_rd_seq)

    int num_cycles = 20;

    bit enable = 1;


    function new(
        string name = "fifo_directed_rd_seq"
    );

        super.new(name);

    endfunction


    virtual task body();

        fifo_rd_item tr;

        repeat (num_cycles) begin

            tr =
                fifo_rd_item::type_id::create("tr");

            start_item(tr);

            tr.en = enable;

            finish_item(tr);

        end

    endtask

endclass


// ==============================================
// DIRECTED VIRTUAL SEQUENCE
// ==============================================

class fifo_directed_vseq extends
    uvm_sequence #(uvm_sequence_item);

    `uvm_object_utils(fifo_directed_vseq)

    `uvm_declare_p_sequencer(
        fifo_virtual_sequencer
    )

    virtual fifo_if #(FIFO_DATA_WIDTH) vif;


    function new(
        string name = "fifo_directed_vseq"
    );

        super.new(name);

    endfunction


    // ==========================================
    // REUSABLE WRITE BURST TASK
    // ==========================================

    task write_burst(
        int cycles,
        bit en,
        bit [FIFO_DATA_WIDTH-1:0] data
    );

        fifo_directed_wr_seq seq;

        seq =
            fifo_directed_wr_seq::type_id::create(
                "write_seq"
            );

        seq.num_cycles = cycles;
        seq.enable     = en;
        seq.base_data  = data;

        seq.start(p_sequencer.wr_sqr);

    endtask


    // ==========================================
    // REUSABLE READ BURST TASK
    // ==========================================

    task read_burst(
        int cycles,
        bit en
    );

        fifo_directed_rd_seq seq;

        seq =
            fifo_directed_rd_seq::type_id::create(
                "read_seq"
            );

        seq.num_cycles = cycles;
        seq.enable     = en;

        seq.start(p_sequencer.rd_sqr);

    endtask


    // ==========================================
    // DIRECTED TEST SCENARIOS
    // ==========================================

    virtual task body();

        if (vif == null)
            `uvm_fatal("NOVIF",
                "Virtual interface not available")

        if (p_sequencer == null)
            `uvm_fatal("NOVSEQR",
                "Virtual sequencer not available")

        if (p_sequencer.wr_sqr == null ||
            p_sequencer.rd_sqr == null)
            `uvm_fatal("NOVSEQR",
                "Physical sequencers not connected")


        // TC01: Verify initial empty state

        if (vif.rd_mon_cb.empty !== 1'b1)
            `uvm_fatal("RESET",
                "FIFO not empty after reset")

        `uvm_info("TC01",
            "Initial empty state verified",
            UVM_NONE)


        // Idle requests for cross coverage

        write_burst(2, 0, 8'h00);

        read_burst(2, 0);


        // TC02: Underflow attempts

        read_burst(4, 1);

        if (vif.rd_mon_cb.empty !== 1'b1)
            `uvm_fatal("UNDERFLOW",
                "Empty flag incorrect after reads")

        `uvm_info("TC02",
            "Underflow requests completed",
            UVM_NONE)


        // ======================================
        // FILL AND DRAIN TWICE
        // ======================================

        for (int round = 0; round < 2; round++) begin

            `uvm_info("ROUND",
                $sformatf(
                    "Starting fill/drain round %0d",
                    round + 1
                ),
                UVM_NONE)


            // 20 write requests:
            // 16 accepted and 4 blocked

            write_burst(
                20,
                1,
                (round == 0) ? 8'h20 : 8'h80
            );


            repeat (2) @(vif.wr_mon_cb);

            #1ps;


            // Check full flag

            if (vif.wr_mon_cb.full !== 1'b1)
                `uvm_fatal("FULL",
                    "FIFO did not become full")


            `uvm_info("FULL_PASS",
                "FIFO full flag verified",
                UVM_NONE)


            // Cover idle while FIFO is full

            write_burst(2, 0, 8'h00);


            // Allow Gray pointer synchronization

            repeat (4) @(vif.rd_mon_cb);


            // Cover idle while read is ready

            read_burst(2, 0);


            // 20 read requests:
            // 16 accepted and 4 blocked

            read_burst(20, 1);


            repeat (2) @(vif.rd_mon_cb);

            #1ps;


            // Check empty flag

            if (vif.rd_mon_cb.empty !== 1'b1)
                `uvm_fatal("EMPTY",
                    "FIFO did not become empty")


            `uvm_info("EMPTY_PASS",
                "FIFO empty flag verified",
                UVM_NONE)


            // Cover idle while FIFO is empty

            read_burst(2, 0);


            // Allow read pointer synchronization

            repeat (4) @(vif.wr_mon_cb);

        end


        `uvm_info("DIRECTED_VSEQ",
            "Both fill/drain rounds completed",
            UVM_NONE)

    endtask

endclass


// ==============================================
// DIRECTED UVM TEST
// ==============================================

class fifo_directed_test extends uvm_test;

    `uvm_component_utils(fifo_directed_test)

    fifo_env env;

    fifo_env_cfg cfg;

    virtual fifo_if #(FIFO_DATA_WIDTH) vif;


    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

    endfunction


    // Build phase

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


    // Run phase

    virtual task run_phase(uvm_phase phase);

        fifo_directed_vseq vseq;

        uvm_report_server srv;

        phase.raise_objection(this);


        // Wait for reset

        wait (vif.rst_n === 1'b1);

        repeat (4) @(vif.wr_mon_cb);

        repeat (4) @(vif.rd_mon_cb);


        // Start directed virtual sequence

        vseq =
            fifo_directed_vseq::type_id::create(
                "vseq"
            );

        vseq.vif = vif;

        vseq.start(env.vseqr);


        // Allow final monitor processing

        repeat (3) @(vif.rd_mon_cb);

        #1ps;

        env.sb.flush_pending();


        // ======================================
        // FINAL CHECKS
        // ======================================

        if (env.sb.accepted_writes != 32)
            `uvm_fatal("WR_COUNT",
                "Expected 32 accepted writes")


        if (env.sb.accepted_reads != 32)
            `uvm_fatal("RD_COUNT",
                "Expected 32 accepted reads")


        if (env.sb.blocked_writes != 8)
            `uvm_fatal("OVERFLOW",
                "Expected 8 blocked writes")


        if (env.sb.blocked_reads != 12)
            `uvm_fatal("UNDERFLOW",
                "Expected 12 blocked reads")


        if (env.sb.matched_reads != 32)
            `uvm_fatal("DATA",
                "Expected 32 matched reads")


        if (env.sb.peak_occupancy != 16)
            `uvm_fatal("OCCUPANCY",
                "FIFO did not reach full capacity")


        if (env.sb.expected_q.size() != 0)
            `uvm_fatal("QUEUE",
                "Scoreboard queue not empty")


        if (vif.rd_mon_cb.empty !== 1'b1)
            `uvm_fatal("EMPTY",
                "DUT FIFO not empty")


        srv = uvm_report_server::get_server();

        if (srv.get_severity_count(UVM_ERROR) != 0)
            `uvm_fatal("ERROR",
                "UVM errors detected")


        `uvm_info("DIRECTED_PASS",
            "UVM DIRECTED VERIFICATION TEST PASSED",
            UVM_NONE)

        phase.drop_objection(this);

    endtask

endclass

endpackage


// ==============================================
// TOP-LEVEL TESTBENCH
// ==============================================

module tb_fifo_uvm_directed;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_directed_test_pkg::*;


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

        run_test("fifo_directed_test");

    end


    initial begin

        #10000;

        $fatal(1, "Directed UVM test timeout");

    end

endmodule
