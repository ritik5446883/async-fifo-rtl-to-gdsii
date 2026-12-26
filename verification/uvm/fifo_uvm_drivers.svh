// =========================================
// Write sequencer
// =========================================

class fifo_wr_sequencer
    extends uvm_sequencer #(fifo_wr_item);

    `uvm_component_utils(fifo_wr_sequencer)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

endclass


// =========================================
// Read sequencer
// =========================================

class fifo_rd_sequencer
    extends uvm_sequencer #(fifo_rd_item);

    `uvm_component_utils(fifo_rd_sequencer)

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction

endclass


// =========================================
// Write driver
// =========================================

class fifo_wr_driver
    extends uvm_driver #(fifo_wr_item);

    `uvm_component_utils(fifo_wr_driver)

    virtual fifo_if #(FIFO_DATA_WIDTH) vif;

    int unsigned completed;
    int unsigned accepted;
    int unsigned blocked;
    int unsigned idle;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "Write driver interface missing")

    endfunction


    task run_phase(uvm_phase phase);

        fifo_wr_item tr;

        forever begin

            @(vif.wr_drv_cb);

            if (vif.rst_n !== 1'b1) begin

                vif.wr_drv_cb.wr_en   <= 0;
                vif.wr_drv_cb.wr_data <= 0;

                continue;

            end

            tr = null;

            seq_item_port.try_next_item(tr);

            if (tr == null) begin

                vif.wr_drv_cb.wr_en <= 0;

            end

            else begin

                // Drive transaction
                vif.wr_drv_cb.wr_en   <= tr.en;
                vif.wr_drv_cb.wr_data <= tr.data;

                // Observe the next sampling edge
                @(vif.wr_mon_cb);

                if (tr.en) begin

                    if (vif.wr_mon_cb.wr_ready === 1'b1)
                        accepted++;
                    else
                        blocked++;

                end

                else
                    idle++;

                completed++;

                seq_item_port.item_done();

            end

        end

    endtask

endclass


// =========================================
// Read driver
// =========================================

class fifo_rd_driver
    extends uvm_driver #(fifo_rd_item);

    `uvm_component_utils(fifo_rd_driver)

    virtual fifo_if #(FIFO_DATA_WIDTH) vif;

    int unsigned completed;
    int unsigned accepted;
    int unsigned blocked;
    int unsigned idle;

    function new(string name, uvm_component parent);
        super.new(name, parent);
    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            virtual fifo_if #(FIFO_DATA_WIDTH)
        )::get(this, "", "vif", vif))
            `uvm_fatal("NOVIF", "Read driver interface missing")

    endfunction


    task run_phase(uvm_phase phase);

        fifo_rd_item tr;

        forever begin

            @(vif.rd_drv_cb);

            if (vif.rst_n !== 1'b1) begin

                vif.rd_drv_cb.rd_en <= 0;

                continue;

            end

            tr = null;

            seq_item_port.try_next_item(tr);

            if (tr == null) begin

                vif.rd_drv_cb.rd_en <= 0;

            end

            else begin

                // Drive transaction
                vif.rd_drv_cb.rd_en <= tr.en;

                // Observe the next sampling edge
                @(vif.rd_mon_cb);

                if (tr.en) begin

                    if (vif.rd_mon_cb.rd_ready === 1'b1)
                        accepted++;
                    else
                        blocked++;

                end

                else
                    idle++;

                completed++;

                seq_item_port.item_done();

            end

        end

    endtask

endclass
