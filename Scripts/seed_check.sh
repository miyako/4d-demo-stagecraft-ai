#!/bin/bash
# Builds a fresh data file from nothing and prints the result.
source "$(dirname "$0")/env.sh"
D="${1:-$ROOT/out/seed}"; rm -rf "$D"; mkdir -p "$D"
timeout 170 "$FOURD" --headless --project="$PROJECT" --data="$D/Stagecraft.4DD" --create-data --skip-onstartup --startup-method=Seed_Run 2>&1 | grep -v "^IndexManager"
