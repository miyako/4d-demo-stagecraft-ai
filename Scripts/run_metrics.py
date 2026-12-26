#!/usr/bin/env python3
"""Tokens and time of the build, from a Claude Code transcript (path as argument). One count per response."""
import json, pathlib, sys, datetime as dt
seen, times, models = {}, [], set()
for line in open(sys.argv[1]):
    try: r = json.loads(line)
    except ValueError: continue
    if r.get("timestamp"): times.append(dt.datetime.fromisoformat(r["timestamp"].replace("Z", "+00:00")))
    m = r.get("message") or {}
    if r.get("type") == "assistant" and m.get("usage"): seen[m["id"]] = m["usage"]; models.add(m.get("model"))
# calls outside the conversation, such as context summaries, are kept beside the transcript
def walk(o):
    if isinstance(o, dict):
        if "output_tokens" in o: seen[f"extra-{len(seen)}"] = o
        else: [walk(v) for v in o.values()]
    elif isinstance(o, list): [walk(v) for v in o]
extra = pathlib.Path(sys.argv[1]).with_suffix("") / "subagents/model-calls/calls.jsonl.record"
if extra.exists(): [walk(json.loads(l)) for l in extra.open()]
start = dt.datetime.fromisoformat(sys.argv[2]) if len(sys.argv) > 2 else min(times)
times = sorted(t for t in times if t >= start)
gaps = [(b - a).total_seconds() for a, b in zip(times, times[1:])]
s = lambda k: sum(u.get(k) or 0 for u in seen.values())
print(models, len(seen), "responses")
for k in ("input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens", "output_tokens"): print(f"{k:30}{s(k):>14,}")
print("from", times[0], "to", times[-1]); print("elapsed min", round(sum(gaps) / 60), "active min", round(sum(g for g in gaps if g <= 300) / 60))
