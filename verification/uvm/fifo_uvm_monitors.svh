// =========================================
// Observed write transaction
// =========================================

class fifo_wr_obs extends uvm_sequence_item;

    logic rst_n;
    logic en;
    logic ready;
    logic full;

    logic [FIFO_DATA_WIDTH-1:0] data;

    realtime timestamp;

    `uvm_object_utils(fifo_wr_obs)

    function new(string name = "fifo_wr_obs");
        super.new(name);
    endfunction

    function bit is_accepted();

        return (rst_n === 1'b1 &&
                en    === 1'b1 &&
                ready === 1'b1);

    endfunction

endclass


// =========================================
// Observed read transaction
// =========================================

class fifo_rd_obs extends uvm_sequence_item;

    logic rst_n;
    logic en;
    logic ready;
    logic empty;
    logic valid;

    logic [FIFO_DATA_WIDTH-1:0] data;

    realtime timestamp;

    `uvm_object_utils(fifo_rd_obs)

    function new(string name = "fifo_rd_obs");
        super.new(name);
    endfunction

    function bit is_accepted();

        return (rst_n === 1'b1 &&
                en    === 1'b1 &&
                ready === 1'b1);

    endfunction

endclass


// =========================================
// Write monitor
// =========================================

class fifo_wr_monitor extends uvm_monitor;

    `uvm_component_utils(fifo_wr_monitor)

    virtual fifo_if #(FIFO_DATA_WIDTH) vif;

    uvm_analysis_port #(fifo_wr_obs) ap;


    function new(string name, uvm_component parent);

        super.new(name, parent);

        ap = new("ap", this);

    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "Write monitor interface missing")

    endfunction


    task run_phase(uvm_phase phase);

        fifo_wr_obs tr;

        forever begin

            @(vif.wr_mon_cb);

            tr = fifo_wr_obs::type_id::create("tr");

            tr.rst_n     = vif.wr_mon_cb.rst_n;
            tr.en        = vif.wr_mon_cb.wr_en;
            tr.ready     = vif.wr_mon_cb.wr_ready;
            tr.full      = vif.wr_mon_cb.full;
            tr.data      = vif.wr_mon_cb.wr_data;
            tr.timestamp = $realtime;

            ap.write(tr);

        end

    endtask

endclass


// =========================================
// Read monitor
// =========================================

class fifo_rd_monitor extends uvm_monitor;

    `uvm_component_utils(fifo_rd_monitor)

    virtual fifo_if #(FIFO_DATA_WIDTH) vif;

    uvm_analysis_port #(fifo_rd_obs) ap;


    function new(string name, uvm_component parent);

        super.new(name, parent);

        ap = new("ap", this);

    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "Read monitor interface missing")

    endfunction


    task run_phase(uvm_phase phase);

        fifo_rd_obs tr;

        forever begin

            @(vif.rd_mon_cb);

            tr = fifo_rd_obs::type_id::create("tr");

            tr.rst_n     = vif.rd_mon_cb.rst_n;
            tr.en        = vif.rd_mon_cb.rd_en;
            tr.ready     = vif.rd_mon_cb.rd_ready;
            tr.empty     = vif.rd_mon_cb.empty;
            tr.valid     = vif.rd_mon_cb.rd_valid;
            tr.data      = vif.rd_mon_cb.rd_data;
            tr.timestamp = $realtime;

            ap.write(tr);

        end

    endtask

endclass
