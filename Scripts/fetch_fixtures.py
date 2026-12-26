#!/usr/bin/env python3
"""Records real answers of the public APIs in Resources/fixtures so that the demo and the tests work offline."""
import json, time, urllib.parse, urllib.request, datetime as dt
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
S = json.loads((ROOT / "Resources/seed/season.json").read_text())
V = {v["code"]: v for v in S["venues"]}
def get(url):
    req = urllib.request.Request(url, headers={"User-Agent": "Stagecraft-Demo/1.0 (4D desktop sample application)"})
    with urllib.request.urlopen(req, timeout=40) as r: return json.loads(r.read())
now = lambda: dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
year_back = lambda s: str(int(s[:4]) - 1) + s[4:]
def write(name, data):
    (ROOT / "Resources/fixtures" / name).write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n"); print(name)
hol = {"fetchedAt": now(), "source": "https://date.nager.at/api/v3/PublicHolidays", "sets": []}
for y in (2026, 2027):
    for c in ("GB", "IE", "NL"):
        hol["sets"].append({"country": c, "year": y, "body": get(f"https://date.nager.at/api/v3/PublicHolidays/{y}/{c}")}); time.sleep(1)
write("holidays.json", hol)
w = {"fetchedAt": now(), "source": "https://archive-api.open-meteo.com/v1/archive", "basis": "a year earlier", "sets": []}
for b in S["bookings"]:
    if b["startsOn"] < "2027-02-09" or b["until"] == "cancelled": continue
    v = V[b["venue"]]
    w["sets"].append({"venue": b["venue"], "body": get(f"https://archive-api.open-meteo.com/v1/archive?latitude={v['latitude']}&longitude={v['longitude']}&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_sum,wind_speed_10m_max&timezone=auto&start_date={year_back(b['startsOn'])}&end_date={year_back(b['endsOn'])}")}); time.sleep(1)
write("weather.json", w)
v = V["HEXH"]
write("nominatim.json", {"fetchedAt": now(), "body": get("https://nominatim.openstreetmap.org/search?" + urllib.parse.urlencode({"format": "jsonv2", "limit": 3, "countrycodes": "gb,ie,nl", "q": "Tyne Green Road, Hexham"}))})
near = {"fetchedAt": now(), "source": "https://overpass-api.de/api/interpreter", "sets": []}
for c in ("HEXH", "DURH", "KLYN", "CANT"):
    v = V[c]
    q = f'[out:json][timeout:20];nwr["tourism"~"^(hotel|guest_house|hostel|apartment)$"](around:900,{v["latitude"]},{v["longitude"]});out center 60;'
    for attempt in range(4):
        try: body = get("https://overpass-api.de/api/interpreter?" + urllib.parse.urlencode({"data": q})); break
        except Exception as e: print(c, e); time.sleep(12)
    else: continue
    near["sets"].append({"venue": c, "body": body}); print(c, len(body["elements"])); time.sleep(4)
write("nearby.json", near)
