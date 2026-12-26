`timescale 1ns/1ps

package fifo_uvm_smoke_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    class fifo_uvm_smoke_test extends uvm_test;

        `uvm_component_utils(fifo_uvm_smoke_test)

        virtual fifo_if #(8) vif;

        function new(
            string name = "fifo_uvm_smoke_test",
            uvm_component parent = null
        );
            super.new(name, parent);
        endfunction


        function void build_phase(uvm_phase phase);

            super.build_phase(phase);

            if (!uvm_config_db#(virtual fifo_if #(8))::get(
                this, "", "vif", vif
            ))
                `uvm_fatal("NOVIF", "FIFO interface not found")

        endfunction


        task run_phase(uvm_phase phase);

            bit read_ready_seen = 0;

            phase.raise_objection(this);

            `uvm_info("SMOKE",
                      "FIFO UVM smoke test started",
                      UVM_LOW)

            // Wait for reset release and synchronization
            wait (vif.rst_n === 1'b1);

            repeat (4) @(vif.wr_mon_cb);
            repeat (4) @(vif.rd_mon_cb);

            if (vif.rd_mon_cb.empty !== 1'b1 ||
                vif.wr_mon_cb.full !== 1'b0)
                `uvm_fatal("RESET", "Incorrect FIFO reset state")

            `uvm_info("RESET",
                      "FIFO reset verification passed",
                      UVM_LOW)

            // Write one data word
            @(vif.wr_drv_cb);

            vif.wr_drv_cb.wr_en   <= 1'b1;
            vif.wr_drv_cb.wr_data <= 8'hA5;

            @(vif.wr_mon_cb);

            if (vif.wr_mon_cb.wr_ready !== 1'b1)
                `uvm_fatal("WRITE", "FIFO write was not accepted")

            @(vif.wr_drv_cb);

            vif.wr_drv_cb.wr_en <= 1'b0;

            `uvm_info("WRITE",
                      "Written data: A5",
                      UVM_LOW)

            // Wait for write pointer synchronization
            for (int i = 0; i < 20; i++) begin

                @(vif.rd_mon_cb);

                if (vif.rd_mon_cb.rd_ready === 1'b1) begin
                    read_ready_seen = 1;
                    break;
                end

            end

            if (!read_ready_seen)
                `uvm_fatal("TIMEOUT", "FIFO never became readable")

            // Read the stored data
            @(vif.rd_drv_cb);

            vif.rd_drv_cb.rd_en <= 1'b1;

            @(vif.rd_mon_cb);

            if (vif.rd_mon_cb.rd_valid !== 1'b1)
                `uvm_fatal("READ", "Read valid not asserted")

            if (vif.rd_mon_cb.rd_data !== 8'hA5)
                `uvm_fatal("DATA", "FIFO data mismatch")

            `uvm_info("READ",
                      "Read data: A5 — MATCH",
                      UVM_LOW)

            @(vif.rd_drv_cb);

            vif.rd_drv_cb.rd_en <= 1'b0;

            @(vif.rd_mon_cb);

            if (vif.rd_mon_cb.empty !== 1'b1)
                `uvm_fatal("EMPTY", "FIFO did not become empty")

            `uvm_info("PASS",
                      "FIFO UVM SMOKE TEST PASSED",
                      UVM_LOW)

            phase.drop_objection(this);

        endtask

    endclass

endpackage



module tb_fifo_uvm_smoke;

    import uvm_pkg::*;
    import fifo_uvm_smoke_pkg::*;

    logic wr_clk = 0;
    logic rd_clk = 0;

    // Independent clocks
    always #5 wr_clk = ~wr_clk;
    always #7 rd_clk = ~rd_clk;

    fifo_if #(8) vif(wr_clk, rd_clk);

    async_fifo #(
        .DATA_WIDTH(8),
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


    // Launch UVM
    initial begin

        uvm_config_db#(virtual fifo_if #(8))::set(
            null, "uvm_test_top", "vif", vif
        );

        run_test("fifo_uvm_smoke_test");

    end


    // Simulation watchdog
    initial begin

        #10000;
        $fatal(1, "UVM smoke test timeout");

    end

endmodule
