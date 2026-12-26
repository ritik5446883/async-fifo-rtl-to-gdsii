`ifndef FIFO_UVM_ENV_SVH
`define FIFO_UVM_ENV_SVH


// ==============================================
// ENVIRONMENT CONFIGURATION
// ==============================================

class fifo_env_cfg extends uvm_object;

    `uvm_object_utils(fifo_env_cfg)

    uvm_active_passive_enum wr_mode = UVM_ACTIVE;
    uvm_active_passive_enum rd_mode = UVM_ACTIVE;

    int unsigned depth = 16;

    function new(string name = "fifo_env_cfg");

        super.new(name);

    endfunction

endclass


// ==============================================
// WRITE AGENT
// ==============================================

class fifo_wr_agent extends uvm_agent;

    `uvm_component_utils(fifo_wr_agent)

    fifo_wr_sequencer sqr;
    fifo_wr_driver    drv;
    fifo_wr_monitor   mon;

    uvm_active_passive_enum mode = UVM_ACTIVE;

    uvm_analysis_port #(fifo_wr_obs) ap;


    // Constructor

    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

        ap = new("ap", this);

    endfunction


    // Build phase

    virtual function void build_phase(
        uvm_phase phase
    );

        super.build_phase(phase);

        if (!uvm_config_db#(
            uvm_active_passive_enum
        )::get(this, "", "mode", mode))

            mode = UVM_ACTIVE;


        // Monitor is always created

        mon = fifo_wr_monitor::type_id::create(
            "mon", this
        );


        // Instantiate active components

        if (mode == UVM_ACTIVE) begin

            sqr = fifo_wr_sequencer::type_id::create(
                "sqr", this
            );

            drv = fifo_wr_driver::type_id::create(
                "drv", this
            );

        end

    endfunction


    // Connect phase

    virtual function void connect_phase(
        uvm_phase phase
    );

        super.connect_phase(phase);

        if (mode == UVM_ACTIVE) begin

            drv.seq_item_port.connect(
                sqr.seq_item_export
            );

        end

        mon.ap.connect(ap);

    endfunction

endclass


// ==============================================
// READ AGENT
// ==============================================

class fifo_rd_agent extends uvm_agent;

    `uvm_component_utils(fifo_rd_agent)

    fifo_rd_sequencer sqr;
    fifo_rd_driver    drv;
    fifo_rd_monitor   mon;

    uvm_active_passive_enum mode = UVM_ACTIVE;

    uvm_analysis_port #(fifo_rd_obs) ap;


    // Constructor

    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

        ap = new("ap", this);

    endfunction


    // Build phase

    virtual function void build_phase(
        uvm_phase phase
    );

        super.build_phase(phase);

        if (!uvm_config_db#(
            uvm_active_passive_enum
        )::get(this, "", "mode", mode))

            mode = UVM_ACTIVE;


        // Monitor is always created

        mon = fifo_rd_monitor::type_id::create(
            "mon", this
        );


        // Instantiate active components

        if (mode == UVM_ACTIVE) begin

            sqr = fifo_rd_sequencer::type_id::create(
                "sqr", this
            );

            drv = fifo_rd_driver::type_id::create(
                "drv", this
            );

        end

    endfunction


    // Connect phase

    virtual function void connect_phase(
        uvm_phase phase
    );

        super.connect_phase(phase);

        if (mode == UVM_ACTIVE) begin

            drv.seq_item_port.connect(
                sqr.seq_item_export
            );

        end

        mon.ap.connect(ap);

    endfunction

endclass


// ==============================================
// COMPLETE FIFO UVM ENVIRONMENT
// ==============================================

class fifo_env extends uvm_env;

    `uvm_component_utils(fifo_env)


    // Configuration

    fifo_env_cfg cfg;


    // Write and read agents

    fifo_wr_agent wr_agent;
    fifo_rd_agent rd_agent;


    // Scoreboard

    fifo_scoreboard sb;


    // Functional coverage subscribers

    fifo_wr_coverage wr_cov;
    fifo_rd_coverage rd_cov;


    // Virtual sequencer

    fifo_virtual_sequencer vseqr;


    // ==========================================
    // CONSTRUCTOR
    // ==========================================

    function new(
        string name,
        uvm_component parent
    );

        super.new(name, parent);

    endfunction


    // ==========================================
    // BUILD PHASE
    // ==========================================

    virtual function void build_phase(
        uvm_phase phase
    );

        super.build_phase(phase);


        // Retrieve configuration

        if (!uvm_config_db#(fifo_env_cfg)::get(
            this, "", "cfg", cfg
        )) begin

            cfg = fifo_env_cfg::type_id::create(
                "cfg"
            );

        end


        // Configure write agent

        uvm_config_db#(
            uvm_active_passive_enum
        )::set(
            this,
            "wr_agent",
            "mode",
            cfg.wr_mode
        );


        // Configure read agent

        uvm_config_db#(
            uvm_active_passive_enum
        )::set(
            this,
            "rd_agent",
            "mode",
            cfg.rd_mode
        );


        // Create write agent

        wr_agent = fifo_wr_agent::type_id::create(
            "wr_agent", this
        );


        // Create read agent

        rd_agent = fifo_rd_agent::type_id::create(
            "rd_agent", this
        );


        // Create scoreboard

        sb = fifo_scoreboard::type_id::create(
            "sb", this
        );

        sb.depth = cfg.depth;


        // Create write coverage subscriber

        wr_cov = fifo_wr_coverage::type_id::create(
            "wr_cov", this
        );


        // Create read coverage subscriber

        rd_cov = fifo_rd_coverage::type_id::create(
            "rd_cov", this
        );


        // Create virtual sequencer
        // when both agents are active

        if (cfg.wr_mode == UVM_ACTIVE &&
            cfg.rd_mode == UVM_ACTIVE) begin

            vseqr =
                fifo_virtual_sequencer::type_id::create(
                    "vseqr", this
                );

        end

    endfunction


    // ==========================================
    // CONNECT PHASE
    // ==========================================

    virtual function void connect_phase(
        uvm_phase phase
    );

        super.connect_phase(phase);


        // Write monitor to scoreboard

        wr_agent.ap.connect(
            sb.wr_imp
        );


        // Read monitor to scoreboard

        rd_agent.ap.connect(
            sb.rd_imp
        );


        // Write monitor to coverage subscriber

        wr_agent.ap.connect(
            wr_cov.analysis_export
        );


        // Read monitor to coverage subscriber

        rd_agent.ap.connect(
            rd_cov.analysis_export
        );


        // Connect physical sequencer handles
        // to the virtual sequencer

        if (vseqr != null) begin

            vseqr.wr_sqr = wr_agent.sqr;

            vseqr.rd_sqr = rd_agent.sqr;

        end

    endfunction

endclass

`endif
