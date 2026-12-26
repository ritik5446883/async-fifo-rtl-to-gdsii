`timescale 1ns/1ps

package fifo_uvm_pkg;

    import uvm_pkg::*;
    `include "uvm_macros.svh"

    localparam int FIFO_DATA_WIDTH = 8;


    // =========================================
    // Write transaction
    // =========================================

    class fifo_wr_item extends uvm_sequence_item;

        rand bit en;
        rand bit [FIFO_DATA_WIDTH-1:0] data;

        constraint c_enable {
            en dist {
                1 := 75,
                0 := 25
            };
        }

        `uvm_object_utils_begin(fifo_wr_item)
            `uvm_field_int(en, UVM_DEFAULT)
            `uvm_field_int(data, UVM_DEFAULT)
        `uvm_object_utils_end

        function new(string name = "fifo_wr_item");
            super.new(name);
        endfunction

    endclass


    // =========================================
    // Read transaction
    // =========================================

    class fifo_rd_item extends uvm_sequence_item;

        rand bit en;

        constraint c_enable {
            en dist {
                1 := 75,
                0 := 25
            };
        }

        `uvm_object_utils_begin(fifo_rd_item)
            `uvm_field_int(en, UVM_DEFAULT)
        `uvm_object_utils_end

        function new(string name = "fifo_rd_item");
            super.new(name);
        endfunction

    endclass


    // =========================================
    // Random write sequence
    // =========================================

    class fifo_wr_sequence
        extends uvm_sequence #(fifo_wr_item);

        `uvm_object_utils(fifo_wr_sequence)

        int unsigned num_cycles = 100;

        function new(string name = "fifo_wr_sequence");
            super.new(name);
        endfunction

        task body();

            fifo_wr_item tr;

            repeat (num_cycles) begin

                tr = fifo_wr_item::type_id::create("tr");

                start_item(tr);

                if (!tr.randomize())
                    `uvm_fatal("RAND", "Write randomization failed")

                finish_item(tr);

            end

        endtask

    endclass


    // =========================================
    // Random read sequence
    // =========================================

    class fifo_rd_sequence
        extends uvm_sequence #(fifo_rd_item);

        `uvm_object_utils(fifo_rd_sequence)

        int unsigned num_cycles = 100;

        function new(string name = "fifo_rd_sequence");
            super.new(name);
        endfunction

        task body();

            fifo_rd_item tr;

            repeat (num_cycles) begin

                tr = fifo_rd_item::type_id::create("tr");

                start_item(tr);

                if (!tr.randomize())
                    `uvm_fatal("RAND", "Read randomization failed")

                finish_item(tr);

            end

        endtask

    endclass
`include "fifo_uvm_drivers.svh"
`include "fifo_uvm_monitors.svh"
`include "fifo_uvm_scoreboard.svh"
`include "fifo_uvm_coverage.svh"
`include "fifo_uvm_virtual.svh"
`include "fifo_uvm_env.svh"


endpackage
