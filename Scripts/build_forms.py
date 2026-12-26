#!/usr/bin/env python3
"""Authors the screen forms. Object name prefixes carry the theme role (see cs.Theme.apply)."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent / "Project/Sources/Forms"
SANS, SERIF = "Helvetica Neue", "Georgia"
CENTER = {"Order", "Number", "Seats", "Needed", "Stock", "Hired", "Packed", "Sold", "Comps", "km", "Hours", "Shows", "Vers.", "m away", "HTTP", "Tick", "Pieces"}
RIGHT = {"A week", "A day", "Takings", "Amount", "Est. takings"}
P = {}
def add(name, **o):
    assert name not in P, name
    P[name] = o
def text(name, x, y, w, h, s, size=12, bold=False, align="left", font=SANS):
    o = dict(type="text", left=x, top=y, width=w, height=h, text=s, fontFamily=font, fontSize=size, textAlign=align)
    if bold: o["fontWeight"] = "bold"
    add(name, **o)
def value(name, x, y, w, h, src, size=12, bold=False, multi=False, align="left", font=SANS):
    o = dict(type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint="text", enterable=False, focusable=False,
             borderStyle="none", fill="transparent", hideFocusRing=True, fontFamily=font, fontSize=size, textAlign=align, multiline="yes" if multi else "no")
    if multi: o["wordwrap"] = "normal"
    if bold: o["fontWeight"] = "bold"
    add(name, **o)
def field(name, x, y, w, src, hint="text", placeholder=None, h=22, fmt=None, events=("onDataChange",)):
    # 4D 21.3 always writes at the top of an input, so the box is a drawing of its own and the
    # borderless input sits inside it, level with the label
    rect("box_" + name[3:], x, y, w, h, 4)
    o = dict(type="input", left=x + 5, top=y + 3, width=w - 10, height=h - 5, dataSource=src, dataSourceTypeHint=hint, fontFamily=SANS, fontSize=12, multiline="no",
             borderStyle="none", events=list(events))
    if h > 30: o.update(multiline="yes", wordwrap="normal")
    if placeholder: o["placeholder"] = placeholder
    if hint == "date": o["dateFormat"] = "systemShort blankIfNull"
    if fmt: o["numberFormat"] = fmt
    add(name, **o)
def rect(name, x, y, w, h, r=8):
    add(name, type="rectangle", left=x, top=y, width=w, height=h, borderRadius=r, stroke="#CCCCCC", fill="#FFFFFF")
def button(name, x, y, w, label, **kw):
    add(name, type="button", left=x, top=y, width=w, height=26, text=label, events=["onClick"], fontFamily=SANS, fontSize=12, **kw)
def drop(name, x, y, w, src):
    add(name, type="dropdown", left=x, top=y, width=w, height=24, dataSource=src, dataSourceTypeHint="object", events=["onDataChange"], fontFamily=SANS, fontSize=12)
def pic(name, x, y, w, h, src):
    add(name, type="input", left=x, top=y, width=w, height=h, dataSource=src, dataSourceTypeHint="picture", pictureFormat="truncatedTopLeft", enterable=False,
        focusable=False, borderStyle="none", fill="transparent", hideFocusRing=True, events=["onClick"], scrollbarHorizontal="hidden", scrollbarVertical="hidden")
def listbox(name, x, y, w, h, key, cols, editable=(), meta=False):
    columns = []
    for i, (title, expr, width) in enumerate(cols):
        c = dict(name=f"{name}_c{i}", dataSource=expr, width=width, minWidth=20, truncateMode="withEllipsis" if width > 90 else "none", enterable=i in editable,
                 verticalAlign="middle", header=dict(name=f"{name}_h{i}", text=title))
        if title in CENTER and not (title == "Number" and name == "lb_docs"): c["textAlign"] = "center"
        if title in RIGHT: c["textAlign"] = "right"
        if title == "Tick": c.update(dataSourceTypeHint="boolean", controlType="checkbox"); c["header"]["text"] = "✓"
        if title in ("Sold", "Comps"): c.update(dataSourceTypeHint="number", numberFormat="###,##0")
        if title in ("Pieces", "Amount") and i in editable: c.update(dataSourceTypeHint="number", numberFormat="###,##0")
        if title == "Takings" and i in editable: c.update(dataSourceTypeHint="number", numberFormat="£###,##0.00")
        columns.append(c)
    assert sum(c[2] for c in cols) <= w - 15, (name, sum(c[2] for c in cols), w)
    o = dict(type="listbox", left=x, top=y, width=w, height=h, listboxType="collection", dataSource=f"Form.{key}", currentItemSource=f"Form.{key}_item",
             columns=columns, selectionMode="single", rowHeight="24px", resizingMode="legacy", scrollbarHorizontal="hidden", borderStyle="none", fontFamily=SANS, fontSize=12,
             horizontalLineStroke="transparent", verticalLineStroke="transparent", events=["onSelectionChange", "onDoubleClick", "onClick", "onDataChange"])
    if meta: o["metaSource"] = "This.meta"
    add(name, **o)
def card(name, x, y, w, h, title=None, tw=None):
    rect("card_" + name, x, y, w, h)
    if title: text("t_" + name + "_h", x + 14, y + 11, tw or w - 28, 18, title, 13, True)
def write(name, cls, pages, w, h, title):
    d = ROOT / name
    d.mkdir(parents=True, exist_ok=True)
    (d / "method.4dm").write_text(f"// All behaviour lives in cs.{cls}; this form method only forwards events.\nIf (FORM Event.code=On Load)\n\tForm.ctl:=cs.{cls}.new()\nEnd if\nForm.ctl.handle(FORM Event)\n")
    (d / "form.4DForm").write_text(json.dumps({"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed", "width": w, "height": h,
        "rightMargin": 0, "bottomMargin": 0, "destination": "detailScreen", "windowTitle": title, "method": "method.4dm", "menuBar": "Menu Bar #1",
        "events": ["onLoad", "onClick", "onDoubleClick", "onSelectionChange", "onDataChange", "onTimer"], "pages": [{"objects": p} for p in pages]}, indent="\t", ensure_ascii=False) + "\n")

W, H, T = 1320, 860, 214
pages = []
def page():
    global P
    P = {}; pages.append(P)

page()  # 0 shell: brand bar, tour strip, heading, prompt desk
rect("bg_main", 0, 0, W, H, 0); rect("bar_top", 0, 0, W, 54, 0); rect("strip_bg", 0, 54, W, 104, 0)
text("s_brand", 20, 11, 160, 32, "Stagecraft", 23, True, font=SERIF)
pic("pic_nav", 176, 0, 810, 54, "Form.navPic")
field("in_quick", 1000, 16, 176, "Form.quick", placeholder="Find anything")
button("btn_tour", 1188, 14, 116, "Walkthrough")
pic("pic_strip", 0, 54, W, 104, "Form.stripPic")
value("t_title", 20, 162, 600, 28, "Form.title", 20, True, font=SERIF)
value("m_subtitle", 20, 190, 600, 17, "Form.subtitle", 12)
value("note_msg", 640, 166, 664, 40, "Form.msg", 12, True, multi=True, align="right")
rect("card_foot", 20, 792, 1280, 58)
value("t_tourTitle", 36, 798, 850, 18, "Form.tourTitle", 13, True)
value("m_tourText", 36, 816, 850, 32, "Form.tourText", 11, multi=True)
button("btn_do", 906, 808, 120, "Do it for me"); button("btn_back", 1034, 808, 76, "Back"); button("btn_next", 1116, 808, 76, "Next"); button("btn_end", 1198, 808, 90, "Finish")
for i in range(1, 10):
    add(f"sc_{i}", type="button", left=-80, top=i * 30, width=20, height=20, text="", shortcutAccel=True, shortcutKey=str(i), events=["onClick"])

page()  # 1 call board
card("bk", 20, T, 436, 568)
value("t_bkVenue", 34, T + 12, 408, 26, "Form.bk.venue", 18, True, font=SERIF)
value("m_bkInfo", 34, T + 40, 408, 17, "Form.bk.info", 12)
pic("pic_life", 34, T + 68, 408, 46, "Form.lifePic")
pic("pic_cues", 26, T + 124, 424, 176, "Form.cuePic")
value("t_bkFacts", 34, T + 312, 408, 200, "Form.bk.facts", 12, multi=True)
button("btn_confirm", 34, T + 528, 128, "Confirm"); button("btn_played", 172, T + 528, 128, "Mark played"); button("btn_cancel", 310, T + 528, 132, "Cancel booking…")
card("day", 468, T, 424, 568)
value("t_dayTitle", 482, T + 10, 260, 20, "Form.dayTitle", 13, True)
button("btn_dayPrev", 746, T + 8, 32, "‹"); button("btn_dayNext", 780, T + 8, 32, "›"); button("btn_call", 816, T + 8, 66, "Call sheet")
pic("pic_day", 478, T + 42, 406, 516, "Form.dayPic")
card("att", 904, T, 396, 568, "Needs a decision")
listbox("lb_att", 912, T + 36, 380, 484, "att", [("What", "This.what", 268), ("Where", "This.where", 96)], meta=True)
button("btn_attOpen", 1160, T + 530, 128, "Go there"); value("m_attNote", 920, T + 534, 230, 18, "Form.attNote", 11)

page()  # 2 route
card("cal", 20, T, 800, 568)
value("t_month", 34, T + 10, 300, 22, "Form.monthTitle", 15, True, font=SERIF)
button("btn_showNew", 466, T + 8, 110, "New show…"); button("btn_showEdit", 582, T + 8, 110, "Edit show…")
button("btn_monPrev", 700, T + 8, 50, "‹"); button("btn_monNext", 756, T + 8, 50, "›")
pic("pic_month", 30, T + 42, 780, 518, "Form.monthPic")
card("map", 832, T, 468, 376)
pic("pic_map", 837, T + 5, 458, 366, "Form.mapPic")
card("legs", 832, T + 386, 468, 182, "Trucks", 80)
drop("dd_driver", 930, T + 393, 190, "Form.dd_driver"); button("btn_driver", 1128, T + 392, 160, "Give the wheel")
listbox("lb_legs", 838, T + 424, 456, 138, "legs", [("Leaves", "This.leaves", 104), ("To", "This.to", 102), ("km", "This.km", 48), ("Hours", "This.hours", 48), ("Driver", "This.driver", 136)])

page()  # 3 company
card("mx", 20, T, 920, 568)
value("t_mxTitle", 34, T + 10, 560, 20, "Form.mxTitle", 13, True)
button("btn_perNew", 612, T + 8, 106, "New person…"); button("btn_perEdit", 724, T + 8, 112, "Edit person…")
button("btn_mxPrev", 844, T + 8, 40, "‹"); button("btn_mxNext", 888, T + 8, 40, "›")
pic("pic_matrix", 30, T + 40, 900, 500, "Form.matrixPic")
value("m_mxKey", 34, T + 545, 890, 16, "Form.mxKey", 11)
card("pp", 952, T, 348, 568)
value("t_ppName", 966, T + 12, 320, 26, "Form.pp.name", 18, True, font=SERIF)
value("m_ppInfo", 966, T + 40, 320, 66, "Form.pp.info", 12, multi=True)
text("t_ppCalls", 966, T + 112, 320, 16, "Next calls", 12, True)
listbox("lb_calls", 958, T + 132, 336, 196, "calls", [("When", "This.when", 112), ("Part or post", "This.role", 206)], meta=True)
text("t_ppAbs", 966, T + 338, 320, 16, "Absences", 12, True)
listbox("lb_abs", 958, T + 358, 336, 124, "absences", [("Dates", "This.dates", 128), ("Reason", "This.reason", 122), ("State", "This.status", 70)])
button("btn_absence", 966, T + 494, 156, "Report absence…"); button("btn_withdraw", 1130, T + 494, 156, "Withdraw absence")
button("btn_relief", 966, T + 528, 320, "Engage a relief for an uncovered part…")

page()  # 4 load
card("pl", 20, T, 736, 568)
value("t_plTitle", 34, T + 10, 500, 20, "Form.plTitle", 13, True)
button("btn_kitNew", 542, T + 8, 98, "New item…"); button("btn_kitEdit", 646, T + 8, 100, "Edit item…")
listbox("lb_lines", 28, T + 40, 720, 484, "lines", [("Item", "This.name", 252), ("Department", "This.category", 86), ("Needed", "This.need", 60), ("Stock", "This.stock", 58), ("Hired", "This.hired", 56), ("Packed", "This.packed", 60), ("State", "This.state", 126)], meta=True)
button("btn_realloc", 34, T + 532, 150, "Look in stock again"); button("btn_hire", 192, T + 532, 130, "Hire the missing"); button("btn_pack", 330, T + 532, 130, "Tick this line"); button("btn_packAll", 468, T + 532, 130, "Tick everything"); button("btn_plPrint", 606, T + 532, 136, "Packing list PDF")
card("tk", 768, T, 532, 568, "The truck", 100)
drop("dd_vehicle", 900, T + 8, 216, "Form.dd_vehicle"); button("btn_load", 1126, T + 7, 160, "Load the truck")
pic("pic_truck", 776, T + 44, 516, 262, "Form.truckPic")
value("t_loadText", 782, T + 316, 504, 36, "Form.loadText", 12, True, multi=True)
listbox("lb_dept", 776, T + 360, 516, 200, "depts", [("Department", "This.category", 170), ("Pieces", "This.pieces", 90), ("Weight", "This.weightText", 110), ("Space", "This.volumeText", 110)])

page()  # 5 venues
card("vn", 20, T, 400, 568, "Venues", 70)
field("in_vFilter", 112, T + 10, 180, "Form.vFilter", placeholder="Name, town or country"); button("btn_vClear", 300, T + 8, 106, "Untick all")
listbox("lb_venues", 28, T + 42, 384, 388, "venues", [("Tick", "This.tick", 30), ("Venue", "This.name", 164), ("Town", "This.city", 118), ("Seats", "This.capacity", 54)], editable=(0,))
value("m_vInfo", 34, T + 436, 372, 60, "Form.vInfo", 11, multi=True)
button("btn_venNew", 34, T + 500, 180, "New venue…"); button("btn_venEdit", 222, T + 500, 184, "Edit this venue…")
button("btn_locate", 34, T + 532, 180, "Locate on OpenStreetMap"); button("btn_vHoliday", 222, T + 532, 184, "Refresh weather")
card("cmp", 432, T, 868, 390)
drop("dd_show", 446, T + 8, 170, "Form.dd_show"); value("t_cmpTitle", 624, T + 11, 72, 18, "Form.cmpTitle", 12, True)
field("in_cmpFrom", 700, T + 9, 96, "Form.cmpFrom", "date"); text("m_cmpTo", 800, T + 12, 18, 16, "to", 12); field("in_cmpTo", 820, T + 9, 96, "Form.cmpTo", "date")
button("btn_cmpPrint", 928, T + 8, 150, "Comparison PDF"); button("btn_pencil", 1086, T + 8, 202, "Pencil the ticked venue…")
pic("pic_plans", 442, T + 40, 848, 344, "Form.plansPic")
card("met", 432, T + 400, 520, 168)
listbox("lb_met", 438, T + 406, 508, 156, "metrics", [("Venue", "This.name", 142), ("Shows", "This.shows", 50), ("Est. takings", "This.potential", 82), ("km", "This.km", 46), ("Hours", "This.hours", 46), ("Holidays", "This.holidays", 126)])
card("bed", 964, T + 400, 336, 168, "Beds near the venue", 150)
button("btn_beds", 1114, T + 406, 84, "Look up"); button("btn_stay", 1202, T + 406, 88, "Book…")
listbox("lb_beds", 970, T + 436, 324, 126, "beds", [("Name", "This.name", 160), ("Kind", "This.kind", 86), ("m away", "This.distanceM", 60)])

page()  # 6 money
card("box", 20, T, 470, 300, "Box office returns", 200)
listbox("lb_perf", 28, T + 38, 454, 222, "perfs", [("Date", "This.day", 90), ("Time", "This.time", 50), ("Performance", "This.kind", 96), ("Sold", "This.sold", 54), ("Comps", "This.comps", 52), ("Takings", "This.takings", 92)], editable=(3, 4, 5))
value("m_boxNote", 34, T + 270, 440, 18, "Form.boxNote", 11)
card("ded", 20, T + 310, 470, 258, "Deductions and credits", 180)
button("btn_line", 366, T + 317, 112, "Add…")
listbox("lb_ded", 28, T + 350, 454, 172, "deds", [("Where", "This.where", 110), ("What", "This.label", 220), ("Amount", "This.amount", 96)])
button("btn_issue", 34, T + 532, 220, "Issue settlement"); button("btn_setPdf", 262, T + 532, 216, "Statement PDF")
card("wf", 502, T, 404, 568)
value("t_wfTitle", 516, T + 10, 380, 20, "Form.wfTitle", 13, True)
pic("pic_fall", 512, T + 40, 384, 450, "Form.fallPic")
value("m_wfNote", 516, T + 498, 376, 62, "Form.wfNote", 11, multi=True)
card("bud", 918, T, 382, 568)
value("t_budTitle", 932, T + 10, 354, 20, "Form.budTitle", 13, True)
pic("pic_budget", 926, T + 38, 366, 296, "Form.budgetPic")
listbox("lb_costs", 924, T + 342, 370, 184, "costs", [("Cost", "This.what", 268), ("Amount", "This.amount", 82)])
button("btn_cost", 932, T + 532, 170, "Record a cost…"); button("btn_reverse", 1112, T + 532, 176, "Reverse this cost")

page()  # 7 documents
card("doc", 20, T, 640, 568, "Issued documents", 150)
drop("dd_docKind", 200, T + 8, 190, "Form.dd_docKind"); button("btn_docIssue", 398, T + 7, 250, "Issue for the selected booking")
listbox("lb_docs", 28, T + 42, 624, 480, "docs", [("Number", "This.number", 78), ("Document", "This.kind", 122), ("For", "This.title", 208), ("Vers.", "This.version", 42), ("Issued", "This.issued", 84), ("State", "This.status", 74)], meta=True)
button("btn_docPdf", 34, T + 532, 150, "Save as PDF"); button("btn_docCheck", 192, T + 532, 190, "Check against the original"); value("m_docNote", 392, T + 536, 256, 18, "Form.docNote", 11)
card("pv", 672, T, 628, 568)
pic("pic_doc", 682, T + 8, 608, 552, "Form.docPic")
button("btn_pgPrev", 686, T + 530, 40, "‹"); button("btn_pgNext", 1246, T + 530, 40, "›")

page()  # 8 find
card("flt", 20, T, 1280, 78)
for n, x, w, s in [("a", 34, 200, "Words"), ("b", 246, 130, "Kind"), ("c", 388, 120, "State"), ("d", 520, 100, "From"), ("e", 632, 100, "To"), ("f", 744, 90, "Seats at least")]:
    text("m_f" + n, x, T + 10, w, 16, s, 11)
field("in_qText", 34, T + 30, 200, "Form.q.text", placeholder="Venue, person, kit, number"); drop("dd_qKind", 246, T + 29, 130, "Form.dd_qKind"); drop("dd_qStatus", 388, T + 29, 120, "Form.dd_qStatus")
field("in_qFrom", 520, T + 30, 100, "Form.q.from", "date"); field("in_qTo", 632, T + 30, 100, "Form.q.to", "date"); field("in_qSeats", 744, T + 30, 90, "Form.q.minSeats", "number", fmt="###,##0;;")
button("btn_find", 850, T + 28, 80, "Find", defaultButton=False); button("btn_clear", 936, T + 28, 80, "Clear"); button("btn_save", 1022, T + 28, 128, "Keep this search…"); button("btn_csv", 1158, T + 28, 130, "Export as CSV")
card("res", 20, T + 88, 920, 480)
value("t_resTitle", 34, T + 98, 400, 18, "Form.resTitle", 13, True); drop("dd_new", 500, T + 96, 160, "Form.dd_new"); button("btn_edit", 668, T + 95, 124, "Edit…"); button("btn_open", 800, T + 95, 128, "Open")
listbox("lb_res", 28, T + 128, 904, 432, "results", [("Kind", "This.kind", 86), ("Reference", "This.ref", 82), ("What", "This.title", 256), ("Detail", "This.detail", 298), ("State", "This.status", 80), ("Date", "This.date", 84)])
card("fac", 952, T + 88, 348, 170, "Narrow down")
pic("pic_facets", 960, T + 118, 332, 134, "Form.facetPic")
card("sav", 952, T + 268, 348, 146, "Kept searches")
listbox("lb_saved", 958, T + 298, 336, 110, "saved", [("Search", "This.label", 300)])
card("rec", 952, T + 424, 348, 144, "Recently opened")
listbox("lb_recent", 958, T + 454, 336, 108, "recent", [("Record", "This.label", 300)])

page()  # 9 settings
card("app", 20, T, 420, 568, "Appearance and habits")
for i, (k, s) in enumerate([("family", "Theme"), ("appearance", "Light or dark"), ("accent", "Accent"), ("density", "List rows"), ("landing", "First page")]):
    text(f"m_s{i}", 36, T + 48 + i * 38, 130, 18, s, 12); drop("dd_" + k, 170, T + 44 + i * 38, 250, "Form.dd_" + k)
add("cb_weather", type="checkbox", left=170, top=T + 236, width=250, height=20, text="Show weather on the call board", dataSource="Form.showWeather", dataSourceTypeHint="boolean", events=["onClick"], fontFamily=SANS, fontSize=12)
pic("pic_theme", 34, T + 270, 392, 180, "Form.themePic")
value("m_prefNote", 36, T + 462, 390, 90, "Form.prefNote", 11, multi=True)
card("dat", 452, T, 420, 250, "The company calendar")
text("m_wd", 468, T + 48, 130, 18, "Working date", 12); field("in_work", 600, T + 45, 120, "Form.workDate", "date"); button("btn_work", 730, T + 43, 128, "Move to this day")
value("m_dataNote", 468, T + 84, 390, 100, "Form.dataNote", 11, multi=True)
button("btn_reset", 468, T + 208, 250, "Rebuild the demonstration season…")
card("svc", 452, T + 260, 420, 308, "Public services")
value("m_svcNote", 468, T + 290, 390, 132, "Form.svcNote", 11, multi=True)
button("btn_hols", 468, T + 432, 190, "Refresh holidays"); button("btn_weather", 668, T + 432, 190, "Refresh weather")
value("t_svcMsg", 468, T + 470, 390, 86, "Form.svcMsg", 12, multi=True)
card("log", 884, T, 416, 568, "What was asked, and when")
listbox("lb_api", 890, T + 36, 404, 524, "api", [("Service", "This.service", 92), ("When", "This.when", 126), ("HTTP", "This.httpStatus", 44), ("Result", "This.result", 124)])
write("Main", "MainController", pages, W, H, "Stagecraft")

pages = []
page()
rect("bg_main", 0, 0, 480, 470, 0); rect("bar_top", 0, 0, 480, 46, 0)
value("s_title", 20, 11, 440, 26, "Form.spec.title", 17, True, font=SERIF)
value("m_intro", 20, 56, 440, 48, "Form.spec.intro", 12, multi=True)
page()
for i in range(6):
    y = 112 + i * 34
    value(f"m_l{i}", 20, y + 3, 130, 18, f"Form.label{i}", 12)
    field(f"in_t{i}", 156, y, 304, f"Form.t{i}"); field(f"in_d{i}", 156, y, 120, f"Form.d{i}", "date"); field(f"in_n{i}", 156, y, 120, f"Form.n{i}", "number", fmt="###,##0.##")
    drop(f"dd_c{i}", 156, y - 1, 304, f"Form.c{i}")
value("t_preview", 20, 322, 440, 90, "Form.preview", 12, multi=True)
value("note_err", 20, 322, 440, 90, "Form.error", 12, True, multi=True)
button("btn_ok", 330, 428, 130, "Save", defaultButton=True); button("btn_no", 236, 428, 86, "Not now", shortcutKey="[Esc]")
write("Ask", "AskDialog", pages, 480, 470, "Stagecraft")

# The record editor: one page per kind of record around a shared frame
pages = []
EW, EH = 1160, 744
def lf(key, label, x, y, w, src=None, hint="text", lw=104, fmt=None, placeholder=None, h=22):
    """Label and field on one row"""
    text("m_l" + key, x, y + 3, lw, 16, label, 12)
    if hint == "drop": drop("dd_" + key, x + lw, y - 1, w, f"Form.dd_{key}")
    else: field("in_" + key, x + lw, y, w, src, hint, placeholder, h=h, fmt=fmt)
INT, DEC, DEC2, POUND = "###,##0", "###,##0.0##", "##0.0####;-##0.0####", "###,##0.##"
page()
rect("bg_main", 0, 0, EW, EH, 0); rect("bar_top", 0, 0, EW, 46, 0)
value("s_title", 20, 10, 640, 28, "Form.title", 18, True, font=SERIF); value("s_state", 680, 15, 460, 18, "Form.state", 12, align="right")
card("foot", 20, 596, 1120, 96)
value("t_effects", 36, 604, 1088, 80, "Form.effects", 12, multi=True); value("note_err", 36, 604, 1088, 80, "Form.error", 12, True, multi=True); value("m_hint", 36, 604, 1088, 80, "Form.hint", 12, multi=True)
button("btn_delete", 20, 704, 130, "Delete…"); button("btn_retire", 158, 704, 130, "Retire"); button("btn_reload", 300, 704, 210, "Open the current version")
button("btn_no", 880, 704, 100, "Close", shortcutKey="[Esc]"); button("btn_ok", 988, 704, 152, "Save", defaultButton=True)

page()  # 1 production
card("show", 20, 58, 372, 292, "The show")
lf("pTitle", "Title", 34, 90, 240, "Form.d.title"); lf("pLine", "Strapline", 34, 118, 240, "Form.d.strapline"); lf("pAuthor", "Written by", 34, 146, 240, "Form.d.author")
lf("pCode", "Code", 34, 174, 90, "Form.d.code", placeholder="automatic"); lf("pattern", "Plays", 34, 202, 240, hint="drop")
lf("pRun", "Runs, minutes", 34, 230, 60, "Form.d.runMinutes", "number", fmt=INT); lf("pInt", "Interval", 216, 230, 60, "Form.d.intervalMinutes", "number", lw=102, fmt=INT)
lf("pFrom", "Tour from", 34, 258, 96, "Form.d.openedOn", "date"); lf("pTo", "to", 246, 258, 96, "Form.d.closesOn", "date", lw=36)
lf("color", "Colour", 34, 286, 150, hint="drop"); add("swatch", type="rectangle", left=300, top=286, width=78, height=22, borderRadius=5, stroke="transparent", fill="#808080")
value("m_pStatus", 34, 318, 344, 18, "Form.pStatus", 11)
card("need", 20, 360, 372, 224, "What it needs from a stage")
lf("pW", "Width, m", 34, 392, 66, "Form.d.stageW", "number", fmt=DEC); lf("pD", "Depth, m", 214, 392, 66, "Form.d.stageD", "number", lw=98, fmt=DEC)
lf("pH", "Flying height, m", 34, 420, 66, "Form.d.flyH", "number", fmt=DEC); lf("pA", "Power, A", 214, 420, 66, "Form.d.powerA", "number", lw=98, fmt=INT)
lf("pIn", "Get-in, hours", 34, 448, 66, "Form.d.getInHours", "number", fmt=INT); lf("pOut", "Get-out, hours", 214, 448, 66, "Form.d.getOutHours", "number", lw=98, fmt=INT)
text("m_needNote", 34, 482, 344, 90, "A first-night performance on the get-in day is only planned when the get-in takes six hours or less.", 11)
card("roles", 404, 58, 416, 526, "Parts and posts", 140)
button("btn_roleAdd", 644, 66, 80, "Add"); button("btn_roleDel", 730, 66, 80, "Remove")
listbox("lb_roles", 412, 98, 400, 232, "roles", [("Part or post", "This.name", 136), ("Played by", "This.who", 160), ("Needed", "This.need", 62)])
lf("rName", "Name", 418, 340, 180, "Form.role.name", lw=60); drop("dd_rDept", 668, 339, 70, "Form.dd_rDept")
add("in_rNeed", type="checkbox", left=746, top=342, width=70, height=18, text="needed", dataSource="Form.role.required", dataSourceTypeHint="boolean", events=["onClick"], fontFamily=SANS, fontSize=12)
text("m_castNote", 418, 374, 380, 16, "Who can play it: the principal first, then the understudies", 11)
listbox("lb_cast", 412, 394, 400, 118, "cast", [("Order", "This.order", 90), ("Name", "This.name", 180), ("Under contract", "This.until", 110)])
drop("dd_actor", 418, 522, 222, "Form.dd_actor"); button("btn_castAdd", 648, 521, 160, "Add as next in line")
button("btn_castUp", 418, 552, 180, "Move up"); button("btn_castDel", 606, 552, 202, "Take off this part")
card("kit", 832, 58, 308, 330, "Kit list", 100)
button("btn_kitDel", 1048, 66, 80, "Remove")
listbox("lb_kit", 840, 98, 292, 250, "kit", [("Item", "This.name", 216), ("Pieces", "This.qty", 54)], editable=(1,))
drop("dd_asset", 842, 355, 196, "Form.dd_asset"); button("btn_kitAdd", 1048, 354, 80, "Add")
card("bud", 832, 398, 308, 186, "Budget, £")
listbox("lb_budget", 840, 428, 292, 150, "budget", [("Category", "This.category", 170), ("Amount", "This.pounds", 96)], editable=(1,))

page()  # 2 venue
card("house", 20, 58, 372, 526, "The house")
lf("vName", "Name", 34, 90, 240, "Form.d.name"); lf("vCode", "Code", 34, 118, 90, "Form.d.code", placeholder="automatic")
lf("vAddress", "Address", 34, 146, 240, "Form.d.address"); lf("vCity", "Town", 34, 174, 240, "Form.d.city"); lf("country", "Country", 34, 202, 160, hint="drop")
lf("vLat", "Latitude", 34, 230, 100, "Form.d.latitude", "number", fmt=DEC2); lf("vLon", "Longitude", 34, 258, 100, "Form.d.longitude", "number", fmt=DEC2)
button("btn_find", 246, 242, 132, "Look up"); value("m_vSource", 34, 288, 344, 32, "Form.vSource", 11, multi=True)
lf("vSeats", "Seats", 34, 326, 70, "Form.d.capacity", "number", fmt=INT)
lf("vContact", "Contact", 34, 354, 240, "Form.d.contact"); lf("vPhone", "Telephone", 34, 382, 160, "Form.d.phone")
text("m_lvNotes", 34, 413, 104, 16, "Notes", 12); field("in_vNotes", 138, 410, 240, "Form.d.notes", h=160)
P["in_vNotes"].update(multiline="yes", wordwrap="normal")
card("stage", 404, 58, 352, 292, "The stage")
lf("vW", "Width, m", 418, 90, 66, "Form.d.stageW", "number", fmt=DEC); lf("vD", "Depth, m", 598, 90, 66, "Form.d.stageD", "number", lw=78, fmt=DEC)
lf("vH", "Flying height, m", 418, 118, 66, "Form.d.flyH", "number", fmt=DEC); lf("vA", "Power, A", 598, 118, 66, "Form.d.powerA", "number", lw=78, fmt=INT)
lf("vLoad", "Loading", 418, 146, 218, "Form.d.loading", placeholder="Level dock, ramp, street…")
lf("vIn", "Get-in from, h", 418, 174, 66, "Form.d.getInFrom", "number", fmt=INT); lf("vCurfew", "Curfew, h", 598, 174, 66, "Form.d.curfew", "number", lw=78, fmt=INT)
text("m_stageNote", 418, 212, 322, 60, "Each venue has one stage. A house with two stages is entered as two venues, so that both can be booked at once.", 11)
card("vbook", 404, 360, 352, 224, "Bookings here")
listbox("lb_vbook", 412, 390, 336, 186, "vbook", [("Dates", "This.dates", 130), ("Show", "This.show", 110), ("State", "This.status", 74)])
card("vplan", 768, 58, 372, 526); drop("dd_vshow", 782, 67, 344, "Form.dd_vshow")
pic("pic_vplan", 774, 100, 360, 476, "Form.vplanPic")

page()  # 3 person
card("who", 20, 58, 372, 526, "The person")
lf("wName", "Name", 34, 90, 240, "Form.d.name"); lf("wCode", "Code", 34, 118, 90, "Form.d.code", placeholder="automatic"); lf("wDept", "Department", 34, 146, 100, hint="drop")
lf("wSkills", "Skills", 34, 174, 240, "Form.d.skills", placeholder="actor, fiddle"); lf("wTown", "Home town", 34, 202, 240, "Form.d.homeTown")
lf("wMail", "E-mail", 34, 230, 240, "Form.d.email"); lf("wPhone", "Telephone", 34, 258, 160, "Form.d.phone"); lf("licence", "Driving licence", 34, 286, 160, hint="drop")
text("m_whoNote", 34, 324, 344, 60, "Only somebody with an HGV licence and a contract can be given a truck.", 11)
card("deals", 404, 58, 736, 300, "Contracts", 120)
button("btn_dealAdd", 958, 66, 80, "Add"); button("btn_dealDel", 1046, 66, 80, "Remove")
listbox("lb_deals", 412, 98, 720, 168, "deals", [("Production", "This.show", 200), ("From", "This.from", 100), ("To", "This.to", 100), ("A week", "This.week", 90), ("A day", "This.day", 80), ("Number", "This.number", 110)])
lf("kShow", "Production", 418, 280, 230, hint="drop", lw=80); lf("kFrom", "From", 750, 280, 96, "Form.deal.startsOn", "date", lw=46); lf("kTo", "To", 906, 280, 96, "Form.deal.endsOn", "date", lw=30)
lf("kWeek", "Weekly fee, £", 418, 312, 90, "Form.deal.weekPounds", "number", lw=80, fmt=POUND); lf("kDay", "Daily allowance, £", 620, 312, 80, "Form.deal.dayPounds", "number", lw=112, fmt=POUND)
card("parts", 404, 368, 736, 216, "Parts and posts")
listbox("lb_parts", 412, 398, 720, 154, "parts", [("Production", "This.show", 200), ("Part or post", "This.role", 240), ("Order", "This.order", 160)])
text("m_partsNote", 418, 558, 700, 16, "Cast somebody in the screen of the production.", 11)

page()  # 4 stock
card("item", 20, 58, 372, 526, "The equipment")
lf("aName", "Name", 34, 90, 230, "Form.d.name", lw=114); lf("aCode", "Code", 34, 118, 90, "Form.d.code", placeholder="automatic", lw=114); lf("category", "Department", 34, 146, 130, hint="drop", lw=114)
lf("aOwned", "Pieces owned", 34, 184, 80, "Form.d.qtyOwned", "number", fmt=INT, lw=114); lf("aRepair", "of which in repair", 34, 212, 80, "Form.d.qtyRepair", "number", fmt=INT, lw=114)
lf("aKg", "Weight each, kg", 34, 250, 80, "Form.d.weightKg", "number", fmt=DEC, lw=114); lf("aM3", "Space each, m³", 34, 278, 80, "Form.d.volumeM3", "number", fmt="##0.0##", lw=114)
lf("aHire", "Hire a day, £", 34, 316, 80, "Form.d.hirePounds", "number", fmt=POUND, lw=114)
text("m_itemNote", 34, 352, 344, 60, "The hire price is what a missing piece costs. Costs already recorded keep the price of their day.", 11)
card("carry", 404, 58, 352, 526, "Shows that carry it")
listbox("lb_carry", 412, 90, 336, 450, "carry", [("Production", "This.show", 230), ("Pieces", "This.qty", 80)])
text("m_carryNote", 418, 558, 320, 16, "Change the number in the screen of the production.", 11)
card("lists", 768, 58, 372, 526, "Packing lists still to come back")
listbox("lb_lists", 776, 90, 356, 486, "lists", [("Where", "This.where", 160), ("Needed", "This.need", 54), ("Stock", "This.stock", 50), ("State", "This.status", 70)])
write("Edit", "EditDialog", pages, EW, EH, "Stagecraft")
print("screen forms written")
