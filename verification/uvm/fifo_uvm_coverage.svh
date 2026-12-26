`ifndef FIFO_UVM_COVERAGE_SVH
`define FIFO_UVM_COVERAGE_SVH

// ==========================================
// WRITE COVERAGE SUBSCRIBER
// ==========================================

class fifo_wr_coverage extends
    uvm_subscriber #(fifo_wr_obs);

    `uvm_component_utils(fifo_wr_coverage)

    int unsigned samples = 0;

    covergroup wr_cg with function sample(
        logic en,
        logic ready,
        logic full,
        logic [FIFO_DATA_WIDTH-1:0] data
    );

        option.per_instance = 1;

        cp_wr_en: coverpoint en {

            bins disabled = {0};
            bins enabled  = {1};

        }

        cp_wr_ready: coverpoint ready {

            bins not_ready = {0};
            bins ready     = {1};

        }

        cp_full: coverpoint full {

            bins not_full = {0};
            bins full     = {1};

        }

        cp_wr_data: coverpoint data
            iff (en && ready) {

            bins zero     = {8'h00};
            bins low      = {[8'h01:8'h7F]};
            bins high     = {[8'h80:8'hFE]};
            bins all_ones = {8'hFF};

        }

        cross_wr_request:
            cross cp_wr_en, cp_wr_ready;

    endgroup


    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

        wr_cg = new();

        wr_cg.set_inst_name(
            {get_full_name(), ".wr_cg"}
        );

    endfunction


    virtual function void write(fifo_wr_obs t);

        if (t.rst_n !== 1'b1)
            return;

        if ($isunknown({t.en, t.ready, t.full}))
            return;

        wr_cg.sample(
            t.en,
            t.ready,
            t.full,
            t.data
        );

        samples++;

    endfunction


    virtual function void report_phase(
        uvm_phase phase
    );

        super.report_phase(phase);

        `uvm_info("WR_COV",
            $sformatf(
                "Write coverage = %0.2f%%, Samples = %0d",
                wr_cg.get_inst_coverage(),
                samples
            ),
            UVM_NONE)

    endfunction

endclass


// ==========================================
// READ COVERAGE SUBSCRIBER
// ==========================================

class fifo_rd_coverage extends
    uvm_subscriber #(fifo_rd_obs);

    `uvm_component_utils(fifo_rd_coverage)

    int unsigned samples = 0;

    covergroup rd_cg with function sample(
        logic en,
        logic ready,
        logic empty,
        logic valid,
        logic [FIFO_DATA_WIDTH-1:0] data
    );

        option.per_instance = 1;

        cp_rd_en: coverpoint en {

            bins disabled = {0};
            bins enabled  = {1};

        }

        cp_rd_ready: coverpoint ready {

            bins not_ready = {0};
            bins ready     = {1};

        }

        cp_empty: coverpoint empty {

            bins not_empty = {0};
            bins empty     = {1};

        }

        cp_rd_valid: coverpoint valid {

            bins invalid = {0};
            bins valid   = {1};

        }

        cp_rd_data: coverpoint data
            iff (en && ready && valid) {

            bins zero     = {8'h00};
            bins low      = {[8'h01:8'h7F]};
            bins high     = {[8'h80:8'hFE]};
            bins all_ones = {8'hFF};

        }

        cross_rd_request:
            cross cp_rd_en, cp_rd_ready;

    endgroup


    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

        rd_cg = new();

        rd_cg.set_inst_name(
            {get_full_name(), ".rd_cg"}
        );

    endfunction


    virtual function void write(fifo_rd_obs t);

        if (t.rst_n !== 1'b1)
            return;

        if ($isunknown(
            {t.en, t.ready, t.empty, t.valid}
        ))
            return;

        rd_cg.sample(
            t.en,
            t.ready,
            t.empty,
            t.valid,
            t.data
        );

        samples++;

    endfunction


    virtual function void report_phase(
        uvm_phase phase
    );

        super.report_phase(phase);

        `uvm_info("RD_COV",
            $sformatf(
                "Read coverage = %0.2f%%, Samples = %0d",
                rd_cg.get_inst_coverage(),
                samples
            ),
            UVM_NONE)

    endfunction

endclass

`endif
