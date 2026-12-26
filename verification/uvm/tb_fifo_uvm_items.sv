`timescale 1ns/1ps

module tb_fifo_uvm_items;

    import uvm_pkg::*;
    import fifo_uvm_pkg::*;

    `include "uvm_macros.svh"

    initial begin

        fifo_wr_item wr;
        fifo_rd_item rd;

        wr = fifo_wr_item::type_id::create("wr");
        rd = fifo_rd_item::type_id::create("rd");

        $display("===== RANDOMIZED WRITE ITEMS =====");

        repeat (10) begin

            if (!wr.randomize())
                $fatal(1, "Write randomization failed");

            $display("WR_EN=%0b DATA=%h",
                     wr.en, wr.data);

        end

        $display("===== RANDOMIZED READ ITEMS =====");

        repeat (10) begin

            if (!rd.randomize())
                $fatal(1, "Read randomization failed");

            $display("RD_EN=%0b", rd.en);

        end


        // Directed inline constraint
        if (!wr.randomize() with {
            en == 1;
            data == 8'hA5;
        })
            $fatal(1, "Directed randomization failed");

        $display("DIRECTED: WR_EN=%0b DATA=%h",
                 wr.en, wr.data);

        $display("UVM TRANSACTION TEST PASSED");

        $finish;

    end

endmodule
