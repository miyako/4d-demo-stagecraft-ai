#!/bin/bash
# Runs the automated checks in 4D on a fresh data file. Result: Evidence/tests.txt
source "$(dirname "$0")/env.sh"
D="$ROOT/out/test"; rm -rf "$D" "$ROOT/Evidence/tests.txt"; mkdir -p "$D"
timeout 170 "$FOURD" --headless --project="$PROJECT" --data="$D/test.4DD" --create-data --skip-onstartup --startup-method=Test_Run 2>&1 | grep -v IndexManager
grep -E "^(FAIL|TOTAL|Finished)" "$ROOT/Evidence/tests.txt"
! grep -q "^FAIL" "$ROOT/Evidence/tests.txt"
