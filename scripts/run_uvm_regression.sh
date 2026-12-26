#!/usr/bin/env bash

set -u
set -o pipefail

# ============================================
# ASYNCHRONOUS FIFO UVM REGRESSION
# ============================================

cd "$(dirname "$0")/.." || exit 1

if ! command -v xrun >/dev/null 2>&1; then

    echo "ERROR: Xcelium environment not loaded"
    exit 1

fi


# ============================================
# REGRESSION CONFIGURATION
# ============================================

OUT_DIR="sim/uvm/regression"

RUN_ID="$(date +%Y%m%d_%H%M%S)_$$"

LOG_DIR="$OUT_DIR/logs_$RUN_ID"

SUMMARY="$OUT_DIR/summary.csv"

mkdir -p "$LOG_DIR"

SEEDS=(101 202 303 404 505)

CYCLES=1000

TOTAL=0
PASSED=0
FAILED=0


# ============================================
# CSV HEADER
# ============================================

echo "Configuration,Seed,Write_Half_PS,Read_Half_PS,Status,Accepted_Writes,Accepted_Reads,Matched_Reads,Blocked_Writes,Blocked_Reads,Reset_Discarded,Peak_Occupancy,Remaining,Write_Coverage,Read_Coverage,Exit_Code" \
    > "$SUMMARY"


# ============================================
# SINGLE REGRESSION TEST
# ============================================

run_test()
{
    local CONFIG="$1"
    local SEED="$2"
    local WR_HALF="$3"
    local RD_HALF="$4"

    local TAG="${CONFIG}_seed${SEED}"

    local LOG="$LOG_DIR/${TAG}.log"

    local CONSOLE="$LOG_DIR/${TAG}.console.log"

    local COVTEST="uvm_${TAG}_${RUN_ID}"

    local STATUS="FAIL"

    local STATS=""

    local WR_COV=""

    local RD_COV=""

    local RC=0


    TOTAL=$((TOTAL + 1))


    echo "================================"
    echo "Running: $TAG"
    echo "Write half-period: $WR_HALF ps"
    echo "Read half-period:  $RD_HALF ps"
    echo "Seed: $SEED"
    echo "================================"


    # Execute Xcelium in batch mode

    xrun -f scripts/uvm_regression.f \
        -svseed "$SEED" \
        +WR_HALF_PS="$WR_HALF" \
        +RD_HALF_PS="$RD_HALF" \
        +RD_PHASE_PS=0 \
        +CYCLES="$CYCLES" \
        -coverage u \
        -covtest "$COVTEST" \
        -input scripts/uvm_run_batch.tcl \
        -l "$LOG" \
        > "$CONSOLE" 2>&1

    RC=$?


    # Extract scoreboard and coverage results

    if [[ -f "$LOG" ]]; then

        STATS=$(awk '
            /\[FIFO_SCOREBOARD\]/ && /Writes=/ {

                for (i = 1; i <= NF; i++) {

                    split($i, a, "=")

                    if (a[1] == "Writes")
                        wr = a[2]

                    if (a[1] == "Reads")
                        rd = a[2]

                    if (a[1] == "Matched")
                        matched = a[2]

                    if (a[1] == "Blocked_WR")
                        bw = a[2]

                    if (a[1] == "Blocked_RD")
                        br = a[2]

                    if (a[1] == "Reset_discarded")
                        discarded = a[2]

                    if (a[1] == "Peak")
                        peak = a[2]

                    if (a[1] == "Remaining")
                        remaining = a[2]

                }

                found = 1
            }

            END {

                if (found)

                    printf "%s,%s,%s,%s,%s,%s,%s,%s",
                        wr, rd, matched, bw, br,
                        discarded, peak, remaining
            }
        ' "$LOG")


        WR_COV=$(sed -n \
            's/.*Write coverage = \([0-9.]*\)%.*/\1/p' \
            "$LOG" | tail -n 1)


        RD_COV=$(sed -n \
            's/.*Read coverage = \([0-9.]*\)%.*/\1/p' \
            "$LOG" | tail -n 1)


        # Determine PASS or FAIL

        if [[ "$RC" -eq 0 ]] && \
            grep -q "UVM RANDOM REGRESSION TEST PASSED" "$LOG" && \
            grep -Eq '^UVM_ERROR[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$LOG" && \
            grep -Eq '^UVM_FATAL[[:space:]]*:[[:space:]]*0[[:space:]]*$' "$LOG" && \
            [[ -n "$STATS" ]] && \
            [[ -n "$WR_COV" ]] && \
            [[ -n "$RD_COV" ]]; then

            STATUS="PASS"

        fi

    fi


    # Handle missing statistics

    if [[ -z "$STATS" ]]; then

        STATS="NA,NA,NA,NA,NA,NA,NA,NA"

    fi

    WR_COV="${WR_COV:-NA}"

    RD_COV="${RD_COV:-NA}"


    # Update regression counters

    if [[ "$STATUS" == "PASS" ]]; then

        PASSED=$((PASSED + 1))

    else

        FAILED=$((FAILED + 1))

        echo "Failure log: $LOG"
        echo "Console log: $CONSOLE"

    fi


    # Write CSV row

    echo "$CONFIG,$SEED,$WR_HALF,$RD_HALF,$STATUS,$STATS,$WR_COV,$RD_COV,$RC" \
        >> "$SUMMARY"


    echo "Result: $STATUS"
    echo "Write coverage: $WR_COV%"
    echo "Read coverage:  $RD_COV%"
    echo

}


# ============================================
# EXECUTE REGRESSION MATRIX
# ============================================

for SEED in "${SEEDS[@]}"; do

    run_test fast_write \
        "$SEED" 5000 7000

    run_test fast_read \
        "$SEED" 8000 4000

    run_test equal_frequency \
        "$SEED" 5000 5000

    run_test extreme_fast_write \
        "$SEED" 2000 10000

    run_test extreme_fast_read \
        "$SEED" 10000 2000

done


# ============================================
# FINAL REGRESSION SUMMARY
# ============================================

echo "================================"
echo "UVM REGRESSION SUMMARY"
echo "================================"
echo "Total tests: $TOTAL"
echo "Passed:      $PASSED"
echo "Failed:      $FAILED"
echo "Report:      $SUMMARY"
echo "Logs:        $LOG_DIR"
echo "================================"


# Aggregate successful transaction counts

awk -F, '
    NR > 1 && $5 == "PASS" {

        writes += $6
        reads += $7
        matched += $8

    }

    END {

        printf "Total accepted writes: %d\n", writes
        printf "Total accepted reads:  %d\n", reads
        printf "Total matched reads:   %d\n", matched

    }
' "$SUMMARY"


if [[ "$FAILED" -ne 0 ]]; then

    exit 1

fi

exit 0
