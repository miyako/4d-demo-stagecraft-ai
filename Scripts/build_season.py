#!/usr/bin/env python3
"""Writes Resources/seed/season.json, the readable source of the demonstration season.
Every person, venue, contract and figure is invented. Towns are real so that maps, holidays and weather are."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent
rows = lambda keys, text: [dict(zip(keys.split(), [conv(c.strip()) for c in l.split("|")])) for l in text.strip().splitlines()]
def conv(s):
    for t in (int, float):
        try: return t(s)
        except ValueError: pass
    return s
S = {"version": "1", "workingDate": "2027-02-10"}
S["productions"] = rows("code title strapline author pattern runMinutes intervalMinutes stageW stageD flyH powerA getInHours getOutHours color openedOn closesOn", """
HOUR|Small Hours|A kitchen, a kettle, three sisters|Imogen Achterberg|studio|85|0|6.0|5.0|4.0|63|5|2|#3E6B8A|2026-09-15|2026-11-14
SALT|The Salt Road|A smuggling story with songs|Tobias Wrenfield|evening|135|20|10.0|8.0|6.5|200|8|4|#A33A4E|2027-01-12|2027-04-10
MIDW|A Midwinter Engine|A clockwork tale for ages 5 and up|Farida Lindqvist|family|75|15|8.0|6.5|5.0|125|6|3|#2C7A78|2027-01-13|2027-04-04""")
S["venues"] = rows("code name city country address latitude longitude capacity stageW stageD flyH powerA loading getInFrom curfew contact notes", """
BASE|Lantern Lane Workshop|Sheffield|GB|Unit 4, Lantern Lane|53.3811|-1.4701|0|12|10|6|125|Level dock|8|22|Production office|Company stores and rehearsal room
SHRW|Severn Playhouse|Shrewsbury|GB|Quay Row|52.7077|-2.7540|420|11.0|9.0|8.0|250|Level dock|9|23|Marguerite Oyelaran|Low bridge on the direct approach, use the ring road
LANC|Castle Hill Theatre|Lancaster|GB|Castle Hill|54.0470|-2.8010|460|11.5|9.0|9.0|250|Ramp, 1 in 12|9|23|Idris Pemberley|Dock shared with the museum until 10:00
HARR|Crescent Theatre|Harrogate|GB|Crescent Gardens|53.9921|-1.5418|510|12.0|9.5|10.0|400|Level dock|9|23|Wilhelmina Stroud|
PERT|Tayside Playhouse|Perth|GB|Riverside Walk|56.3950|-3.4308|480|11.0|8.5|8.0|250|Level dock|9|23|Callum Birrell|
DURH|Elvet Stage|Durham|GB|Old Elvet|54.7743|-1.5706|440|10.5|8.5|7.5|250|Street, 20 m push|9|23|Noor Haddadin|Truck may stop outside for 40 minutes only
HEXH|Tyne Green Playhouse|Hexham|GB|Tyne Green Road|54.9740|-2.1010|360|10.0|8.0|7.0|200|Level dock|9|23|Beatrix Fallowell|Tight stage: no wing space on prompt side
KLYN|Customs Quay Theatre|King's Lynn|GB|Purfleet Quay|52.7535|0.3935|400|10.5|8.5|7.0|200|Ramp, 1 in 10|9|23|Osric Mbeki|
CARD|Teifi Stage|Cardigan|GB|Quay Street|52.0838|-4.6608|340|10.0|8.0|6.5|200|Street, 10 m push|9|22|Eluned Prosser|
LUDL|Buttermarket Hall|Ludlow|GB|Broad Street|52.3667|-2.7180|280|8.5|7.0|5.0|125|Stairs, 6 steps|9|22|Rufus Tanqueray|Everything must fit through a 1.1 m door
TRUR|Lemon Street Stage|Truro|GB|Lemon Street|50.2611|-5.0530|430|10.5|9.0|7.5|125|Level dock|9|23|Demelza Okonjo|
LEWE|Cliffe Hall|Lewes|GB|Cliffe High Street|50.8738|0.0170|300|9.0|7.0|5.5|125|Street, 15 m push|9|22|Perpetua Vance|
CANT|Westgate Playhouse|Canterbury|GB|Westgate Grove|51.2815|1.0760|450|11.0|9.0|8.0|250|Level dock|9|23|Anselm Kirwan|
BUXT|Spa Studio|Buxton|GB|Spa Terrace|53.2590|-1.9140|240|8.0|6.5|5.0|125|Ramp, 1 in 8|9|22|Harriet Nakagawa|
STIR|Bannock Rooms|Stirling|GB|Spittal Street|56.1190|-3.9410|310|9.0|7.5|6.0|125|Street, 5 m push|9|23|Lachlan Eze|
FROM|Catherine Yard Theatre|Frome|GB|Catherine Yard|51.2300|-2.3220|260|8.5|7.0|5.5|125|Level dock|9|22|Sorrel Abernathy|
KILK|Nore Stage|Kilkenny|IE|Canal Walk|52.6500|-7.2490|390|10.5|8.5|7.5|200|Level dock|9|23|Aoife Delacour|Parade route passes the dock on 17 March
GALW|Corrib Playhouse|Galway|IE|Nun's Island|53.2720|-9.0590|470|11.0|9.0|8.5|250|Level dock|9|23|Fiachra Munroe|
SLIG|Garavogue Hall|Sligo|IE|Riverside|54.2710|-8.4700|290|8.5|7.0|5.5|125|Ramp, 1 in 12|9|22|Saoirse Whitlock|
DELF|Theater aan de Gracht|Delft|NL|Oude Delft|52.0110|4.3560|410|10.5|8.5|8.0|250|Level dock|9|23|Maartje van Houten|
HAAR|Spaarnezaal|Haarlem|NL|Spaarne|52.3800|4.6400|330|9.0|7.5|6.0|160|Canal bridge, 7.5 t limit|9|22|Joris Hendrikse|Use the 12-tonne truck: the bridge will not take the big one""")
S["people"] = rows("code name kind skills homeTown licence production fee perDiem absentFrom absentTo reason", """
P01|Rosalind Ekwueme|Cast|actor, singer|Leeds||SALT|68000|2600|||
P02|Magnus Tredwell|Cast|actor, fiddle|Glasgow||SALT|62000|2600|||
P03|Ottoline Marsh|Cast|actor, singer|Bristol||SALT|60000|2600|||
P04|Jonah Abara|Cast|actor, accordion|Hull||SALT|60000|2600|||
P05|Cressida Voss|Cast|actor|York||SALT|58000|2600|||
P06|Emrys Calloway|Cast|actor, bass|Swansea||SALT|58000|2600|||
P07|Dilys Farouk|Cast|actor, singer|Cardiff||SALT|58000|2600|||
P08|Theo Lanchester|Cast|actor, guitar, swing|Norwich||SALT|56000|2600|||
P09|Winifred Osei|Crew|stage management|Sheffield||SALT|64000|2600|||
P10|Kit Barraclough|Crew|stage management, props|Halifax||SALT|56000|2600|||
P11|Anneliese Dray|Crew|lighting|Derby|HGV class 1|SALT|61000|2600|||
P12|Rafferty Singh|Crew|sound|Leicester||SALT|61000|2600|||
P13|Mabel Thackray|Crew|wardrobe|Barnsley||SALT|56000|2600|||
P14|Caspian Doyle|Cast|actor, puppeteer|Liverpool||MIDW|58000|2600|||
P15|Yusra Penhaligon|Cast|actor, puppeteer|Penzance||MIDW|58000|2600|||
P16|Bertram Solanke|Cast|actor, trombone|London||MIDW|58000|2600|||
P17|Linnea Croft|Cast|actor, singer|Newcastle||MIDW|56000|2600|||
P18|Ambrose Kettlewell|Cast|puppeteer, swing|Bradford||MIDW|54000|2600|2027-02-15|2027-02-21|Shoulder injury
P19|Philippa Adjei|Crew|stage management|Nottingham||MIDW|62000|2600|||
P20|Hamish Oduya|Crew|lighting, sound|Dundee|HGV class 2|MIDW|60000|2600|||
P21|Verity Langstaff|Crew|sound, puppets|Lincoln||MIDW|58000|2600|2027-02-18|2027-02-19|Family funeral
P22|Solomon Greaves|Crew|carpentry|Doncaster|HGV class 1|MIDW|57000|2600|||
P23|Delphine Marlowe|Cast|actor|Brighton||HOUR|56000|2400|||
P24|Agatha Nwosu|Cast|actor|Birmingham||HOUR|56000|2400|||
P25|Freya Lindgren|Cast|actor|Edinburgh||HOUR|56000|2400|||
P26|Barnaby Quill|Crew|stage management, lighting|Sheffield|HGV class 2|HOUR|60000|2400|||
P27|Ines Hathersage|Crew|sound, wardrobe|Matlock||HOUR|56000|2400|||""")
# production | role | department | required | principal and understudies in order
S["roles"] = rows("production name department required people", """
SALT|Mercy Tallow|Cast|1|P01 P03 P08
SALT|Captain Jory|Cast|1|P02 P06 P08
SALT|Annis Tallow|Cast|1|P03 P07 P08
SALT|The Exciseman|Cast|1|P04 P06 P08
SALT|Widow Crane|Cast|1|P05 P07 P08
SALT|Tam Pascoe|Cast|1|P06 P08
SALT|Lizzie Crane|Cast|1|P07 P08
SALT|Stage manager|Crew|1|P09 P10
SALT|Deputy stage manager|Crew|1|P10 P13
SALT|Lighting operator|Crew|1|P11 P12
SALT|Sound operator|Crew|1|P12 P11
SALT|Wardrobe|Crew|0|P13 P10
MIDW|The Clockmaker|Cast|1|P14 P16
MIDW|Pim|Cast|1|P15 P17
MIDW|The Mayor|Cast|1|P16 P18
MIDW|Winter|Cast|1|P17 P15
MIDW|Bird puppets|Cast|1|P18 P21
MIDW|Stage manager|Crew|1|P19 P22
MIDW|Lighting operator|Crew|1|P20 P19
MIDW|Sound and puppet care|Crew|0|P21 P20
MIDW|Stage carpenter|Crew|1|P22 P20
HOUR|Joan|Cast|1|P23
HOUR|Clem|Cast|1|P24
HOUR|Little Ruth|Cast|1|P25
HOUR|Stage manager|Crew|1|P26 P27
HOUR|Sound and wardrobe|Crew|0|P27 P26""")
# owned, repairNow (sent for repair on the working date), quantities per show
S["assets"] = rows("code name category owned repairNow weightKg volumeM3 hireDay SALT MIDW HOUR", """
SC-01|Salt cottage wall flat, 3.6 m|Scenery|8|0|62|0.85|2500|8|0|0
SC-02|Harbour deck platform, 2 × 1 m|Scenery|16|0|48|0.32|1100|16|0|0
SC-03|Mast and rigging|Scenery|1|0|210|2.6|9000|1|0|0
SC-04|Painted seacloth|Scenery|2|0|55|0.7|3000|2|0|0
SC-05|Engine wheel, 2.4 m|Scenery|1|0|240|3.1|9500|0|1|0
SC-06|Snow bag and pulleys|Scenery|2|0|38|0.45|1800|0|2|0
SC-07|Workshop bench on wheels|Scenery|2|0|130|1.6|3500|0|2|0
SC-08|Arched window flat|Scenery|4|0|58|0.8|2400|0|4|0
SC-09|Kitchen wall|Scenery|3|0|45|0.6|2200|0|0|3
SC-10|Stage weight, 20 kg|Scenery|40|0|20|0.008|50|18|14|6
SC-11|Black masking leg|Scenery|12|0|11|0.09|400|6|6|0
CO-01|Costume rail, The Salt Road|Costume|4|0|62|1.1|900|4|0|0
CO-02|Costume rail, A Midwinter Engine|Costume|3|0|58|1.1|900|0|3|0
CO-03|Wardrobe skip|Costume|6|0|48|0.55|600|3|2|1
CO-04|Washing machine in flight case|Costume|2|0|95|0.7|1500|1|1|0
LX-01|LED profile spot|Lighting|44|0|14|0.11|1800|24|16|0
LX-02|LED wash light|Lighting|28|0|9|0.08|1400|14|12|4
LX-03|Moving head|Lighting|12|0|27|0.19|5200|6|4|0
LX-04|Dimmer rack|Lighting|4|0|88|0.5|3200|2|1|1
LX-05|Lighting desk|Lighting|3|0|34|0.25|7500|1|1|1
LX-06|Lighting cable trunk|Lighting|10|0|120|0.6|900|4|3|1
LX-07|Hazer|Lighting|3|0|24|0.14|2800|1|1|0
SN-01|Line speaker|Sound|12|0|36|0.22|3000|6|4|2
SN-02|Subwoofer|Sound|4|0|58|0.38|2600|2|2|0
SN-03|Digital mixer|Sound|3|0|29|0.2|6800|1|1|1
SN-04|Radio microphone pack|Sound|16|3|1.4|0.01|2400|9|6|0
SN-05|Radio receiver rack|Sound|3|0|31|0.2|4200|1|1|0
SN-06|Sound cable trunk|Sound|6|0|90|0.5|800|2|2|1
PR-01|Props skip|Props|8|0|44|0.5|500|3|3|1
PR-02|Rowing boat|Props|1|0|96|2.4|6000|1|0|0
PR-03|Clockwork bird puppet|Props|5|0|4|0.12|2000|0|5|0
PR-04|Shadow screen|Props|1|0|32|0.4|1200|0|1|0
PR-05|Kitchen table and four chairs|Props|1|0|52|1.1|1600|0|0|1
PR-06|Oil lantern, LED flame|Props|10|0|1.2|0.02|300|10|0|0""")
S["vehicles"] = rows("code name payloadKg volumeM3", """
BERT|Bertha, 18-tonne|8200|48
JUNO|Juno, 12-tonne|5600|38
PIPX|Pip, 3.5-tonne van|1150|15""")
S["trucks"] = {"SALT": ["BERT", "P11"], "MIDW": ["JUNO", "P22"], "HOUR": ["PIPX", "P26"]}
S["contracts"] = {"SALT": ["2027-01-04", "2027-04-11"], "MIDW": ["2027-01-04", "2027-04-05"], "HOUR": ["2026-09-07", "2026-11-15"]}
S["budget"] = {}
# until: how far the booking has come by the working date
S["bookings"] = rows("production venue startsOn endsOn deal guarantee split ticket house until", """
HOUR|BUXT|2026-09-15|2026-09-19|versus|420000|65|1600|71|settled
HOUR|FROM|2026-09-22|2026-09-26|split|0|70|1600|64|settled
HOUR|LEWE|2026-09-29|2026-10-03|versus|480000|65|1800|82|settled
HOUR|CANT|2026-10-06|2026-10-10|guarantee|650000|0|1700|49|settled
HOUR|LUDL|2026-10-13|2026-10-17|split|0|72|1500|77|settled
HOUR|STIR|2026-10-27|2026-10-31|versus|450000|65|1600|58|settled
HOUR|SLIG|2026-11-03|2026-11-07|guarantee|600000|0|1700|69|settled
HOUR|GALW|2026-11-10|2026-11-14|versus|700000|60|1800|53|settled
SALT|SHRW|2027-01-12|2027-01-16|versus|1100000|70|2500|66|settled
MIDW|BUXT|2027-01-13|2027-01-17|split|0|72|1400|74|settled
SALT|LANC|2027-01-19|2027-01-23|versus|1200000|70|2500|61|settled
MIDW|LUDL|2027-01-20|2027-01-24|guarantee|950000|0|1350|81|settled
SALT|HARR|2027-01-26|2027-01-30|split|0|72|2700|73|settled
MIDW|FROM|2027-01-27|2027-01-31|split|0|72|1400|68|settled
SALT|PERT|2027-02-02|2027-02-06|versus|1250000|70|2600|58|played
MIDW|LEWE|2027-02-03|2027-02-07|versus|800000|70|1500|88|settled
SALT|DURH|2027-02-09|2027-02-13|versus|1150000|70|2500|64|resident
MIDW|CANT|2027-02-10|2027-02-14|versus|900000|68|1450|70|resident
SALT|HEXH|2027-02-16|2027-02-20|guarantee|1450000|0|2300|65|ready
MIDW|SHRW|2027-02-17|2027-02-21|split|0|70|1450|65|ready
SALT|KLYN|2027-02-23|2027-02-27|split|0|72|2400|65|confirmed
MIDW|LANC|2027-02-24|2027-02-28|versus|900000|70|1450|65|confirmed
SALT|LEWE|2027-03-02|2027-03-06|split|0|75|2500|65|pencilled
MIDW|HARR|2027-03-03|2027-03-07|versus|1000000|70|1500|65|confirmed
SALT|CARD|2027-03-09|2027-03-13|guarantee|1350000|0|2200|65|confirmed
MIDW|PERT|2027-03-10|2027-03-14|split|0|70|1450|65|cancelled
MIDW|STIR|2027-03-10|2027-03-14|versus|850000|70|1450|65|pencilled
SALT|KILK|2027-03-16|2027-03-20|versus|1300000|70|2600|65|confirmed
MIDW|SLIG|2027-03-17|2027-03-21|guarantee|900000|0|1400|65|pencilled
SALT|GALW|2027-03-23|2027-03-27|versus|1300000|68|2700|65|pencilled
MIDW|HEXH|2027-03-24|2027-03-28|split|0|70|1400|65|pencilled
MIDW|HAAR|2027-03-31|2027-04-04|versus|1000000|70|1700|65|pencilled
SALT|DELF|2027-04-06|2027-04-10|guarantee|1600000|0|2800|65|confirmed""")
S["hotels"] = ["The Lamplighter", "Weir House", "Three Herons", "Station Rooms", "The Old Granary", "Harbour Rest", "The Copper Kettle"]
out = ROOT / "Resources/seed/season.json"
out.write_text(json.dumps(S, ensure_ascii=False, indent=1) + "\n")
print({k: len(v) for k, v in S.items()})
