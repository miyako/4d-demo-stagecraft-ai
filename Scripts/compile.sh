#!/bin/bash
# Compiles the project with 4D itself and prints the errors. Result: Evidence/compile.json
source "$(dirname "$0")/env.sh"
rm -f "$ROOT/Evidence/compile.json"
timeout 170 "$FOURD" --headless --project="$PROJECT" --dataless --skip-onstartup --startup-method=Build_Compile
python3 - "$ROOT/Evidence/compile.json" <<'P'
import json,sys
r=json.load(open(sys.argv[1])); e=r["errors"]
print("compiled:",r["success"],"messages:",len(e))
for x in e: print("error" if x.get("isError") else "warning", x.get("code",{}).get("path") if isinstance(x.get("code"),dict) else "", x.get("line"), x["message"])
sys.exit(0 if r["success"] else 1)
P
