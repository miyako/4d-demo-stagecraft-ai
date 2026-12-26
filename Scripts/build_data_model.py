#!/usr/bin/env python3
"""Writes docs/DATA_MODEL.md from the catalog, so the document cannot drift from the schema."""
import re, pathlib, xml.etree.ElementTree as ET
R = pathlib.Path(__file__).resolve().parent.parent
PURPOSE = {
 "Production": "A show on tour: performance pattern, set footprint, fit-up times", "Role": "A part or a crew post of a production",
 "Person": "Actor, stage crew or driver", "Contract": "Engagement for a production and period, weekly fee",
 "Casting": "Who may play a part: principal (priority 1) and understudies", "Absence": "A period somebody cannot work",
 "Venue": "Theatre with stage dimensions, access and position", "Booking": "One week at one venue: dates, deal and state",
 "Performance": "One show, with box office returns", "CastCall": "One person called for one part in one performance",
 "Asset": "Costume, scenery, lighting, sound or props in stock", "ManifestLine": "What a production always travels with",
 "PackingList": "The load for one booking", "PackingLine": "Needed, allocated, hired and packed quantity of one asset",
 "Vehicle": "Truck with payload and volume", "Journey": "Truck movement to a booking", "Stay": "Rooms booked for the company",
 "BudgetLine": "Planned amount per production and category", "Cost": "A cost, or the reversal of one", "Settlement": "Issued settlement version",
 "SettlementLine": "Deduction, recharge or credit", "IssuedDocument": "Frozen snapshot of a printed document",
 "PublicHoliday": "Cache of Nager.Date", "WeatherDay": "Cache of Open-Meteo", "NearbyPlace": "Cache of Overpass",
 "AuditEntry": "State changes of business records", "Counter": "Document and record numbers", "ApiLog": "Every request: URL, time, status, payload", "AppMeta": "Seed version and working date"}
TYPES = {"1": "Boolean", "3": "Integer 16", "4": "Integer", "5": "Integer 64", "6": "Real", "8": "Date", "9": "Time", "10": "Text", "14": "Long text", "12": "Picture", "18": "Blob", "21": "Object"}
root = ET.parse(R / "Project/Sources/catalog.4DCatalog").getroot()
out = ["# Data model", "", "Generated from `catalog.4DCatalog` by `Scripts/build_data_model.py`. All amounts are integer pence. Dates are local calendar dates; `startMin` is minutes after midnight.", ""]
rels = []
for r in root.findall("relation"):
    a = {f.get("kind"): f for f in r.findall("related_field")}
    def tab(k): return a[k].find("field_ref/table_ref").get("name")
    def fld(k): return a[k].find("field_ref").get("name")
    rels.append((tab("source"), fld("source"), tab("destination"), r.get("name_Nto1"), r.get("name_1toN")))
out += ["```mermaid", "erDiagram"] + [f"  {d} ||--o{{ {s} : {n}" for s, _, d, _, n in rels] + ["```", "", f"## Tables ({len(root.findall('table'))})", ""]
for t in root.findall("table"):
    n = t.get("name"); assert n in PURPOSE, n
    out += [f"### {n}", "", PURPOSE[n] + ".", "", ", ".join(f"`{f.get('name')}` {TYPES.get(f.get('type'), 'type ' + f.get('type'))}" for f in t.findall("field")), ""]
out += [f"## Relations ({len(rels)})", "", "| Many | Key | One | From many | From one |", "|---|---|---|---|---|"]
out += [f"| {s} | `{f}` | {d} | `{a}` | `{b}` |" for s, f, d, a, b in rels]
(R / "docs/DATA_MODEL.md").write_text("\n".join(out) + "\n"); print(len(rels), "relations")
