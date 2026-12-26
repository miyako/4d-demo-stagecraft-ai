#!/bin/bash
# Acceptance in the real 4D application: a fresh data file, a scripted run with screenshots, quit,
# reopen, check persistence. Needs a logged-in macOS session. "look" only photographs the pages.
source "$(dirname "$0")/env.sh"
OUT="$ROOT/out/gui"; MODES="${*:-evidence verify}"
rm -rf "$OUT"; mkdir -p "$OUT/Data" "$OUT/exports"
for mode in $MODES; do
	timeout 200 "$FOURD" --project="$PROJECT" --data="$OUT/Data/gui.4DD" --create-data --user-param="$mode" 2>&1 | grep -v IndexManager
	cat "$OUT/$mode.txt"
done
