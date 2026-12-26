#!/bin/bash
# Copies the results of the last evidence run into the repository: Evidence/, docs/screenshots, docs/samples.
source "$(dirname "$0")/env.sh"
G="$ROOT/out/gui"
grep -q "TOTAL .* failed 0" "$G/evidence.txt" && grep -q "TOTAL .* failed 0" "$G/verify.txt" || { echo "The last evidence run has failures; nothing copied."; exit 1; }
mkdir -p "$ROOT/docs/screenshots" "$ROOT/docs/samples"
cp "$G/evidence.txt" "$ROOT/Evidence/acceptance.txt"; cp "$G/verify.txt" "$ROOT/Evidence/reopened.txt"
cp "$G"/screens/*.png "$ROOT/docs/screenshots/"
for f in "$G"/exports/*; do n="$(basename "$f")"; cp "$f" "$ROOT/docs/samples/$(echo "$n" | tr ' ' '-')"; done
ls "$ROOT/docs/samples"
