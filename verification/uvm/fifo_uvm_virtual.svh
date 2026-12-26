`ifndef FIFO_UVM_VIRTUAL_SVH
`define FIFO_UVM_VIRTUAL_SVH


// ==============================================
// VIRTUAL SEQUENCER
// ==============================================

class fifo_virtual_sequencer extends
    uvm_sequencer #(uvm_sequence_item);

    `uvm_component_utils(fifo_virtual_sequencer)

    fifo_wr_sequencer wr_sqr;
    fifo_rd_sequencer rd_sqr;


    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

    endfunction

endclass


// ==============================================
// DRAIN SEQUENCE
// ==============================================

class fifo_vseq_drain extends
    uvm_sequence #(fifo_rd_item);

    `uvm_object_utils(fifo_vseq_drain)

    int num_cycles = 32;


    function new(
        string name = "fifo_vseq_drain"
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


// ==============================================
// RANDOMIZED VIRTUAL SEQUENCE
// ==============================================

class fifo_random_vseq extends
    uvm_sequence #(uvm_sequence_item);

    `uvm_object_utils(fifo_random_vseq)

    `uvm_declare_p_sequencer(
        fifo_virtual_sequencer
    )


    int num_wr_cycles = 100;
    int num_rd_cycles = 100;
    int drain_cycles  = 32;


    function new(
        string name = "fifo_random_vseq"
    );

        super.new(name);

    endfunction


    virtual task body();

        fifo_wr_sequence wr_seq;
        fifo_rd_sequence rd_seq;

        fifo_vseq_drain drain_seq;


        if (p_sequencer == null)
            `uvm_fatal("VSEQ",
                "Virtual sequencer not available")

        if (p_sequencer.wr_sqr == null ||
            p_sequencer.rd_sqr == null)
            `uvm_fatal("VSEQ",
                "Physical sequencers not connected")


        `uvm_info("VSEQ_START",
            "Random virtual sequence started",
            UVM_LOW)


        // Create write and read sequences

        wr_seq =
            fifo_wr_sequence::type_id::create(
                "wr_seq"
            );

        rd_seq =
            fifo_rd_sequence::type_id::create(
                "rd_seq"
            );


        // Configure sequence lengths

        wr_seq.num_cycles = num_wr_cycles;
        rd_seq.num_cycles = num_rd_cycles;


        // Start concurrent transactions

        fork

            wr_seq.start(p_sequencer.wr_sqr);

            rd_seq.start(p_sequencer.rd_sqr);

        join


        `uvm_info("VSEQ_RANDOM_DONE",
            "Concurrent random sequences completed",
            UVM_LOW)


        // Drain FIFO

        drain_seq =
            fifo_vseq_drain::type_id::create(
                "drain_seq"
            );

        drain_seq.num_cycles = drain_cycles;

        drain_seq.start(p_sequencer.rd_sqr);


        `uvm_info("VSEQ_DONE",
            "Virtual sequence completed",
            UVM_LOW)

    endtask

endclass

`endif
