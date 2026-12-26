
#!/usr/bin/env bash

set -u

cd "$(dirname "$0")/.." || exit 1

mkdir -p sim/param_regression

SUMMARY="sim/param_regression/summary.csv"

echo "Configuration,Seed,Status" > "$SUMMARY"

TOTAL=0
PASSED=0
FAILED=0

TESTS=(
    tb_fifo_d2_w1
    tb_fifo_d4_w4
    tb_fifo_d8_w8
    tb_fifo_d16_w8
    tb_fifo_d16_w16
    tb_fifo_d32_w32
    tb_fifo_d64_w8
)

for TOP in "${TESTS[@]}"
do

    for SEED in 101 202
    do

        TOTAL=$((TOTAL + 1))

        NAME="${TOP}_seed${SEED}"

        LOG="sim/param_regression/${NAME}.log"

        echo "Running: $NAME"

        xrun -sv -access +rwc \
            -f scripts/param_sim.f \
            -top "$TOP" \
            -svseed "$SEED" \
            +WR_HALF_PS=5000 \
            +RD_HALF_PS=7000 \
            +NUM_CYCLES=1000 \
            -input scripts/run_batch.tcl \
            -l "$LOG" \
            </dev/null >"${LOG}.console" 2>&1

        RC=$?

        if [ "$RC" -eq 0 ] &&
           grep -q "^RANDOMIZED TEST PASSED" "$LOG" &&
           grep -q "Accepted write events" "$LOG" &&
           ! grep -q "SVA_FAIL" "$LOG"
        then

            STATUS="PASS"
            PASSED=$((PASSED + 1))

        else

            STATUS="FAIL"
            FAILED=$((FAILED + 1))

        fi

        echo "$TOP,$SEED,$STATUS" >> "$SUMMARY"

        echo "Result: $STATUS"
        echo "-------------------------"

    done

done

echo "============================="
echo "PARAMETER REGRESSION SUMMARY"
echo "============================="
echo "Total tests: $TOTAL"
echo "Passed:      $PASSED"
echo "Failed:      $FAILED"
echo "Report:      $SUMMARY"
echo "============================="

if [ "$FAILED" -ne 0 ]; then
    exit 1
fi

exit 0

