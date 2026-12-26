`timescale 1ns/1ps

package fifo_driver_test_pkg;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    `include "uvm_macros.svh"

    class fifo_driver_test extends uvm_test;

        `uvm_component_utils(fifo_driver_test)

        fifo_wr_sequencer wr_sqr;
        fifo_rd_sequencer rd_sqr;

        fifo_wr_driver wr_drv;
        fifo_rd_driver rd_drv;

        virtual fifo_if #(FIFO_DATA_WIDTH) vif;


        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction


        // Create UVM components
        function void build_phase(uvm_phase phase);

            super.build_phase(phase);

            wr_sqr = fifo_wr_sequencer::type_id::create(
                "wr_sqr", this
            );

            rd_sqr = fifo_rd_sequencer::type_id::create(
                "rd_sqr", this
            );

            wr_drv = fifo_wr_driver::type_id::create(
                "wr_drv", this
            );

            rd_drv = fifo_rd_driver::type_id::create(
                "rd_drv", this
            );

            if (!uvm_config_db#(
                virtual fifo_if #(FIFO_DATA_WIDTH)
            )::get(this, "", "vif", vif))
                `uvm_fatal("NOVIF", "Test interface missing")

        endfunction


        // Connect sequencers and drivers
        function void connect_phase(uvm_phase phase);

            super.connect_phase(phase);

            wr_drv.seq_item_port.connect(
                wr_sqr.seq_item_export
            );

            rd_drv.seq_item_port.connect(
                rd_sqr.seq_item_export
            );

        endfunction


        function void end_of_elaboration_phase(
            uvm_phase phase
        );

            super.end_of_elaboration_phase(phase);

            uvm_top.print_topology();

        endfunction


        task run_phase(uvm_phase phase);

            fifo_wr_sequence wr_seq;
            fifo_rd_sequence rd_seq;

            phase.raise_objection(this);

            wait (vif.rst_n === 1'b1);

            repeat (4) @(vif.wr_mon_cb);
            repeat (4) @(vif.rd_mon_cb);


            // Create sequences
            wr_seq = fifo_wr_sequence::type_id::create(
                "wr_seq"
            );

            rd_seq = fifo_rd_sequence::type_id::create(
                "rd_seq"
            );

            wr_seq.num_cycles = 100;
            rd_seq.num_cycles = 100;

            `uvm_info("START",
                      "Starting concurrent FIFO sequences",
                      UVM_LOW)


            // Run both clock domains independently
            fork
                wr_seq.start(wr_sqr);
                rd_seq.start(rd_sqr);
            join


            // Allow both drivers to return to idle
            repeat (2) @(vif.wr_mon_cb);
            repeat (2) @(vif.rd_mon_cb);


            // Transaction summary
            `uvm_info("WR_SUMMARY",
                $sformatf(
                    "Completed=%0d Accepted=%0d Blocked=%0d Idle=%0d",
                    wr_drv.completed,
                    wr_drv.accepted,
                    wr_drv.blocked,
                    wr_drv.idle
                ),
                UVM_LOW
            )

            `uvm_info("RD_SUMMARY",
                $sformatf(
                    "Completed=%0d Accepted=%0d Blocked=%0d Idle=%0d",
                    rd_drv.completed,
                    rd_drv.accepted,
                    rd_drv.blocked,
                    rd_drv.idle
                ),
                UVM_LOW
            )


            // Check driver transaction accounting
            if (wr_drv.completed != 100 ||
                rd_drv.completed != 100)
                `uvm_fatal("COUNT",
                           "Incomplete driver transactions")

            if (wr_drv.completed !=
                wr_drv.accepted +
                wr_drv.blocked +
                wr_drv.idle)
                `uvm_fatal("COUNT",
                           "Write accounting mismatch")

            if (rd_drv.completed !=
                rd_drv.accepted +
                rd_drv.blocked +
                rd_drv.idle)
                `uvm_fatal("COUNT",
                           "Read accounting mismatch")

            if (wr_drv.accepted == 0 ||
                rd_drv.accepted == 0)
                `uvm_fatal("COUNT",
                           "No successful data transfers")

            `uvm_info("PASS",
                      "UVM DRIVER INTEGRATION TEST PASSED",
                      UVM_LOW)

            phase.drop_objection(this);

        endtask

    endclass

endpackage



module tb_fifo_uvm_drivers;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;
    import fifo_driver_test_pkg::*;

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


    initial begin

        vif.rst_n   = 0;
        vif.wr_en   = 0;
        vif.rd_en   = 0;
        vif.wr_data = 0;

        #40;

        vif.rst_n = 1;

    end


    initial begin

        // Interface access for test and child components
        uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::set(null, "uvm_test_top*", "vif", vif);

        run_test("fifo_driver_test");

    end


    initial begin

        #10000;
        $fatal(1, "Driver integration test timeout");

    end

endmodule
