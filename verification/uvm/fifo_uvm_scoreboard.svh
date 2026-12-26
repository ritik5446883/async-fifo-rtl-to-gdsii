// Declare two independent analysis implementations
`uvm_analysis_imp_decl(_wr)
`uvm_analysis_imp_decl(_rd)


class fifo_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(fifo_scoreboard)

    // Analysis implementations
    uvm_analysis_imp_wr #(
        fifo_wr_obs, fifo_scoreboard
    ) wr_imp;

    uvm_analysis_imp_rd #(
        fifo_rd_obs, fifo_scoreboard
    ) rd_imp;


    // Reference FIFO
    logic [FIFO_DATA_WIDTH-1:0] expected_q[$];

    int unsigned depth = 16;

    // Statistics
    int unsigned accepted_writes;
    int unsigned accepted_reads;
    int unsigned matched_reads;
    int unsigned blocked_writes;
    int unsigned blocked_reads;
    int unsigned reset_discarded;
    int unsigned peak_occupancy;


    // Pending observations for a common timestamp
    fifo_wr_obs pending_wr;
    fifo_rd_obs pending_rd;

    realtime batch_time;
    bit batch_valid;


    function new(string name, uvm_component parent);

        super.new(name, parent);

        wr_imp = new("wr_imp", this);
        rd_imp = new("rd_imp", this);

    endfunction


    // =========================================
    // Advance to a new observation timestamp
    // =========================================

    function void advance_batch(realtime ts);

        if (batch_valid) begin

            if (ts < batch_time)
                `uvm_fatal("TIME", "Out-of-order observation")

            if (ts > batch_time)
                flush_pending();

        end

        if (!batch_valid) begin

            batch_time = ts;
            batch_valid = 1;

        end

    endfunction


    // =========================================
    // Receive write monitor observations
    // =========================================

    function void write_wr(fifo_wr_obs tr);

        advance_batch(tr.timestamp);

        if (pending_wr != null)
            `uvm_fatal("DUP_WR",
                       "Duplicate write-edge observation")

        pending_wr = tr;

    endfunction


    // =========================================
    // Receive read monitor observations
    // =========================================

    function void write_rd(fifo_rd_obs tr);

        advance_batch(tr.timestamp);

        if (pending_rd != null)
            `uvm_fatal("DUP_RD",
                       "Duplicate read-edge observation")

        pending_rd = tr;

    endfunction


    // =========================================
    // Process observations deterministically
    // =========================================

    function void flush_pending();

        logic [FIFO_DATA_WIDTH-1:0] expected_data;

        bit wr_accept;
        bit rd_accept;
        bit reset_active;

        int pre_occupancy;

        if (!batch_valid)
            return;


        // Detect reset
        reset_active = 0;

        if (pending_wr != null)
            if (pending_wr.rst_n !== 1'b1)
                reset_active = 1;

        if (pending_rd != null)
            if (pending_rd.rst_n !== 1'b1)
                reset_active = 1;


        if (reset_active) begin

            reset_discarded += expected_q.size();

            expected_q.delete();

            pending_wr = null;
            pending_rd = null;
            batch_valid = 0;

            return;

        end


        pre_occupancy = expected_q.size();

        wr_accept = 0;
        rd_accept = 0;


        // Decode write request
        if (pending_wr != null) begin

            if ($isunknown({
                pending_wr.en,
                pending_wr.ready,
                pending_wr.full
            }))
                `uvm_error("WR_X",
                           "Unknown write-side control")

            wr_accept = pending_wr.is_accepted();

            if (pending_wr.en === 1'b1 && !wr_accept)
                blocked_writes++;

        end


        // Decode read request
        if (pending_rd != null) begin

            if ($isunknown({
                pending_rd.en,
                pending_rd.ready,
                pending_rd.empty
            }))
                `uvm_error("RD_X",
                           "Unknown read-side control")

            rd_accept = pending_rd.is_accepted();

            if (pending_rd.en === 1'b1 && !rd_accept)
                blocked_reads++;

            // Registered read-valid must match acceptance
            if (pending_rd.valid !== rd_accept)
                `uvm_error("RD_VALID",
                           "Read-valid does not match acceptance")

        end


        // =====================================
        // Process read first
        // =====================================

        if (rd_accept) begin

            accepted_reads++;

            if (pre_occupancy == 0) begin

                `uvm_error("UNDERFLOW",
                           "Read accepted while model empty")

            end

            else begin

                expected_data = expected_q.pop_front();

                if (pending_rd.data !== expected_data) begin

                    `uvm_error("DATA_MISMATCH",
                        $sformatf(
                            "Expected=%h Actual=%h Time=%0t",
                            expected_data,
                            pending_rd.data,
                            batch_time
                        )
                    )

                end

                else begin

                    matched_reads++;

                    `uvm_info("DATA_MATCH",
                        $sformatf(
                            "Expected=%h Actual=%h",
                            expected_data,
                            pending_rd.data
                        ),
                        UVM_HIGH
                    )

                end

            end

        end


        // =====================================
        // Process write
        // =====================================

        if (wr_accept) begin

            accepted_writes++;

            if (pre_occupancy >= depth) begin

                `uvm_error("OVERFLOW",
                           "Write accepted while model full")

            end

            else begin

                if ($isunknown(pending_wr.data))
                    `uvm_error("WR_DATA_X",
                               "Accepted unknown write data")

                expected_q.push_back(pending_wr.data);

                if (expected_q.size() > peak_occupancy)
                    peak_occupancy = expected_q.size();

            end

        end


        // Clear processed observations
        pending_wr = null;
        pending_rd = null;
        batch_valid = 0;

    endfunction


    // =========================================
    // Final accounting checks
    // =========================================

    function void check_phase(uvm_phase phase);

        super.check_phase(phase);

        flush_pending();

        if (accepted_writes !=
            accepted_reads +
            reset_discarded +
            expected_q.size())

            `uvm_error("ACCOUNTING",
                       "FIFO transaction accounting mismatch")

        if (matched_reads != accepted_reads)

            `uvm_error("MATCH_COUNT",
                       "Not all accepted reads matched")

    endfunction


    // =========================================
    // Final report
    // =========================================

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info("FIFO_SCOREBOARD",
            $sformatf(
                "Writes=%0d Reads=%0d Matched=%0d Blocked_WR=%0d Blocked_RD=%0d Reset_discarded=%0d Peak=%0d Remaining=%0d",
                accepted_writes,
                accepted_reads,
                matched_reads,
                blocked_writes,
                blocked_reads,
                reset_discarded,
                peak_occupancy,
                expected_q.size()
            ),
            UVM_LOW
        )

    endfunction

endclass
