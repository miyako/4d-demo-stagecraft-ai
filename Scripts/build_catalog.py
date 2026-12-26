#!/usr/bin/env python3
"""Generates Project/Sources/catalog.4DCatalog with stable UUIDs. The schema is documented in docs/DOMAIN.md."""
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
# I integer (money is integer pence), R real, B boolean, D date, A text up to 255, T long text, O object. "!" = unique, "?" = nullable
T = {"I": 4, "R": 6, "B": 1, "D": 8, "A": 10, "T": 14, "O": 21}
TABLES = {
 "Production": "code:A! title:A strapline:A author:A status:A pattern:A runMinutes:I intervalMinutes:I stageW:R stageD:R flyH:R powerA:I getInHours:I getOutHours:I color:A openedOn:D closesOn:D retired:B",
 "Role": "productionID:I name:A department:A required:B sortOrder:I retired:B",
 "Person": "code:A! name:A kind:A skills:A homeTown:A email:A phone:A licence:A active:B",
 "Contract": "number:A! personID:I productionID:I startsOn:D endsOn:D weeklyFee:I perDiem:I status:A",
 "Casting": "roleID:I personID:I priority:I",
 "Absence": "personID:I fromOn:D toOn:D reason:A status:A recordedOn:D",
 "Venue": "code:A! name:A city:A country:A address:A latitude:R longitude:R capacity:I stageW:R stageD:R flyH:R powerA:I loading:A getInFrom:I curfew:I contact:A phone:A notes:T geoSource:A geocodedAt:A retired:B",
 "Booking": "number:A! productionID:I venueID:I status:A pencilRank:I startsOn:D endsOn:D dealType:A guarantee:I splitPct:R vatPct:R avgTicket:I targetPct:R confirmedOn:D playedOn:D settledOn:D cancelledOn:D cancelReason:A notes:T revision:I asPlayed:O",
 "Performance": "bookingID:I onDate:D startMin:I kind:A status:A ticketsSold:I comps:I gross:I",
 "CastCall": "performanceID:I roleID:I personID:I? originalPersonID:I status:A",
 "Asset": "code:A! name:A category:A qtyOwned:I qtyRepair:I weightKg:R volumeM3:R hireDay:I retired:B",
 "ManifestLine": "productionID:I assetID:I qty:I loadOrder:I",
 "PackingList": "number:A! bookingID:I vehicleID:I? status:A loadedOn:D loadedBy:A",
 "PackingLine": "packingListID:I assetID:I qtyRequired:I qtyAllocated:I qtyHired:I qtyPacked:I unitWeight:R unitVolume:R",
 "Vehicle": "code:A! name:A payloadKg:R volumeM3:R",
 "Journey": "bookingID:I vehicleID:I? driverID:I? fromPlace:A toPlace:A departOn:D departHour:I distanceKm:R driveHours:R crossing:B status:A",
 "Stay": "bookingID:I hotel:A rooms:I nights:I rate:I checkIn:D checkOut:D status:A source:A osmRef:A",
 "BudgetLine": "productionID:I category:A planned:I",
 "Cost": "bookingID:I category:A description:A amount:I onDate:D reversesID:I dedupeKey:A",
 "Settlement": "number:A bookingID:I version:I status:A gross:I vat:I offTop:I net:I share:I recharges:I due:I issuedOn:D reason:A",
 "SettlementLine": "bookingID:I kind:A label:A amount:I",
 "IssuedDocument": "number:A kind:A title:A version:I bookingID:I? productionID:I issuedOn:D status:A checksum:A dedupeKey:A snapshot:O",
 "PublicHoliday": "country:A onDate:D name:A localName:A national:B regions:A fetchedAt:A",
 "WeatherDay": "venueID:I onDate:D basis:A code:I tMin:R tMax:R rain:R wind:R fetchedAt:A",
 "NearbyPlace": "venueID:I osmRef:A name:A kind:A distanceM:I latitude:R longitude:R fetchedAt:A",
 "AuditEntry": "atTime:A entity:A entityID:I action:A fromState:A toState:A detail:A",
 "Counter": "name:A! current:I",
 "ApiLog": "service:A url:T fetchedAt:A httpStatus:I success:B detail:A payload:T",
 "AppMeta": "metaKey:A! metaValue:A",
}
# many table, foreign key, one table, N->1 name, 1->N name
RELATIONS = [
 ("Role", "productionID", "Production", "production", "roles"),
 ("Contract", "personID", "Person", "person", "contracts"),
 ("Contract", "productionID", "Production", "production", "contracts"),
 ("Casting", "roleID", "Role", "role", "castings"),
 ("Casting", "personID", "Person", "person", "castings"),
 ("Absence", "personID", "Person", "person", "absences"),
 ("Booking", "productionID", "Production", "production", "bookings"),
 ("Booking", "venueID", "Venue", "venue", "bookings"),
 ("Performance", "bookingID", "Booking", "booking", "performances"),
 ("CastCall", "performanceID", "Performance", "performance", "calls"),
 ("CastCall", "roleID", "Role", "role", "calls"),
 ("CastCall", "personID", "Person", "person", "calls"),
 ("ManifestLine", "productionID", "Production", "production", "manifest"),
 ("ManifestLine", "assetID", "Asset", "asset", "manifestLines"),
 ("PackingList", "bookingID", "Booking", "booking", "packingLists"),
 ("PackingList", "vehicleID", "Vehicle", "vehicle", "packingLists"),
 ("PackingLine", "packingListID", "PackingList", "packingList", "lines"),
 ("PackingLine", "assetID", "Asset", "asset", "packingLines"),
 ("Journey", "bookingID", "Booking", "booking", "journeys"),
 ("Journey", "vehicleID", "Vehicle", "vehicle", "journeys"),
 ("Journey", "driverID", "Person", "driver", "journeys"),
 ("Stay", "bookingID", "Booking", "booking", "stays"),
 ("BudgetLine", "productionID", "Production", "production", "budget"),
 ("Cost", "bookingID", "Booking", "booking", "costs"),
 ("Settlement", "bookingID", "Booking", "booking", "settlements"),
 ("SettlementLine", "bookingID", "Booking", "booking", "settlementLines"),
 ("IssuedDocument", "bookingID", "Booking", "booking", "documents"),
 ("IssuedDocument", "productionID", "Production", "production", "documents"),
 ("WeatherDay", "venueID", "Venue", "venue", "weather"),
 ("NearbyPlace", "venueID", "Venue", "venue", "nearby"),
]
INDEXED = {"onDate", "status", "startsOn", "endsOn", "fromOn", "dedupeKey", "number", "country"}
def u(p, t, f=0): return f"{p}{t:03d}{f:04d}".ljust(32, "0")
names = list(TABLES)
info, out, idx = {}, [], []
out.append('<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE base SYSTEM "http://www.4d.com/dtd/2007/base.dtd" >\n<base name="Stagecraft" uuid="%s" collation_locale="en-gb">\n\t<schema name="DEFAULT_SCHEMA"/>' % u("B", 7))
def index(t, f, unique=False, typ=7):
    ti, fields = info[t]
    idx.append(f'\t<index kind="regular" unique_keys="{str(unique).lower()}" uuid="{u("C", ti, fields[f])}" type="{typ}">\n\t\t<field_ref uuid="{u("F", ti, fields[f])}" name="{f}">\n\t\t\t<table_ref uuid="{u("A", ti)}" name="{t}"/>\n\t\t</field_ref>\n\t</index>')
uniques = set()
for ti, t in enumerate(names, 1):
    fields = {"ID": 1}
    out.append(f'\t<table name="{t}" uuid="{u("A", ti)}" id="{ti}">')
    out.append(f'\t\t<field name="ID" uuid="{u("F", ti, 1)}" type="4" unique="true" autosequence="true" not_null="true" id="1"/>')
    for fi, col in enumerate(TABLES[t].split(), 2):
        n, k = col.split(":")
        fields[n] = fi
        extra = ' limiting_length="255"' if k[0] == "A" else ""
        if k.endswith("!"): extra += ' unique="true"'; uniques.add((t, n))
        if k[0] != "O" and not k.endswith("?"): extra += ' never_null="true"'
        if k[0] == "O": extra += ' blob_switch_size="2147483647"'
        out.append(f'\t\t<field name="{n}" uuid="{u("F", ti, fi)}" type="{T[k[0]]}"{extra} id="{fi}"/>')
    out.append(f'\t\t<primary_key field_name="ID" field_uuid="{u("F", ti, 1)}"/>\n\t</table>')
    info[t] = (ti, fields)
for t in names:
    index(t, "ID", True)
    fks = {r[1] for r in RELATIONS if r[0] == t}
    for f in info[t][1]:
        if (t, f) in uniques: index(t, f, True)
        elif f in fks or f in INDEXED: index(t, f, False, 3 if f == "status" else 7)
for ri, (m, fk, o, n1, nn) in enumerate(RELATIONS, 1):
    mi, mf = info[m]; oi, _ = info[o]
    out.append(f'\t<relation name_Nto1="{n1}" name_1toN="{nn}" uuid="{u("D", ri)}" auto_load_Nto1="false" auto_load_1toN="false" integrity="reject" state="1">\n\t\t<related_field kind="source">\n\t\t\t<field_ref uuid="{u("F", mi, mf[fk])}" name="{fk}"><table_ref uuid="{u("A", mi)}" name="{m}"/></field_ref>\n\t\t</related_field>\n\t\t<related_field kind="destination">\n\t\t\t<field_ref uuid="{u("F", oi, 1)}" name="ID"><table_ref uuid="{u("A", oi)}" name="{o}"/></field_ref>\n\t\t</related_field>\n\t</relation>')
out += idx
out.append('\t<base_extra>\n\t\t<journal_file journal_file_enabled="false"/>\n\t</base_extra>\n</base>')
(ROOT / "Project/Sources/catalog.4DCatalog").write_text("\n".join(out) + "\n")
print(len(names), "tables", len(RELATIONS), "relations")
