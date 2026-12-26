
#!/usr/bin/env bash

set -u

cd "$(dirname "$0")/.." || exit 1

mkdir -p sim/regression_sva
mkdir -p sim/regression_sva/waves

SUMMARY="sim/regression_sva/summary.csv"

echo "Configuration,Seed,Write_Half_PS,Read_Half_PS,Status,Accepted_Writes,Accepted_Reads,Blocked_Writes,Blocked_Reads,Peak_Occupancy,Remaining" > "$SUMMARY"

TOTAL=0
PASSED=0
FAILED=0

# Extract a statistic from the simulation log
get_stat() {
    awk -F= -v name="$1" '
        $1 ~ name {
            gsub(/[[:space:]]/, "", $2)
            print $2
            found=1
            exit
        }
        END {
            if (!found)
                print "NA"
        }
    ' "$2"
}

run_test() {

    NAME="$1"
    WR_HALF="$2"
    RD_HALF="$3"
    SEED="$4"

    TEST="${NAME}_seed${SEED}"

    LOG="sim/regression_sva/${TEST}.log"
    CONSOLE="sim/regression_sva/${TEST}.console"

    TOTAL=$((TOTAL + 1))

    echo "Running: $TEST"

    xrun -sv -access +rwc \
        -f scripts/random_sva_sim.f \
        -top tb_async_fifo_random \
        -svseed "$SEED" \
        +WR_HALF_PS="$WR_HALF" \
        +RD_HALF_PS="$RD_HALF" \
        +NUM_CYCLES=1000 \
        -input scripts/run_batch.tcl \
        -l "$LOG" \
        </dev/null >"$CONSOLE" 2>&1

    RC=$?

    if [ "$RC" -eq 0 ] &&
       grep -q "^RANDOMIZED TEST PASSED" "$LOG"
    then

        STATUS="PASS"
        PASSED=$((PASSED + 1))

        if [ -f sim/async_fifo_random.vcd ]; then
            cp sim/async_fifo_random.vcd \
                "sim/regression_sva/waves/${TEST}.vcd"
        fi

    else

        STATUS="FAIL"
        FAILED=$((FAILED + 1))

    fi

    AW=$(get_stat "Accepted writes" "$LOG")
    AR=$(get_stat "Accepted reads" "$LOG")

    BW=$(get_stat "Blocked writes" "$LOG")
    BR=$(get_stat "Blocked reads" "$LOG")

    PEAK=$(get_stat "Peak occupancy" "$LOG")
    REM=$(get_stat "Remaining words" "$LOG")

    echo "$NAME,$SEED,$WR_HALF,$RD_HALF,$STATUS,$AW,$AR,$BW,$BR,$PEAK,$REM" >> "$SUMMARY"

    echo "Result: $STATUS"
    echo "-----------------------------"

}

# Execute all configurations and seeds
for SEED in 101 202 303
do

    run_test fast_write 5000 7000 "$SEED"

    run_test fast_read 8000 4000 "$SEED"

    run_test equal_frequency 5000 5000 "$SEED"

    run_test extreme_fast_write 2000 10000 "$SEED"

    run_test extreme_fast_read 10000 2000 "$SEED"

done

echo "================================"
echo "REGRESSION SUMMARY"
echo "================================"
echo "Total tests: $TOTAL"
echo "Passed:      $PASSED"
echo "Failed:      $FAILED"
echo "Report:      $SUMMARY"
echo "================================"

if [ "$FAILED" -ne 0 ]; then
    exit 1
fi

exit 0

