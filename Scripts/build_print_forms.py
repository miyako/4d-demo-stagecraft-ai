#!/usr/bin/env python3
"""Generates the Doc_* print forms (A4, 523 pt of content, 18 pt in from the printable edge). Table layouts mirror cs.PdfRenderer.layout()."""
import json
from pathlib import Path
ROOT = Path(__file__).resolve().parent.parent / "Project/Sources/Forms"
W, INSET = 523, 18
INK, MUTED, RED, LINE, ALT = "#2B1A1D", "#786560", "#8C1D38", "#E6DBCD", "#F7F2EA"
LAYOUTS = {
 "show": [(0, 120, 0), (120, 50, 0), (170, 120, 0), (290, 60, 1), (350, 60, 1), (410, 110, 1)],
 "money": [(0, 390, 0), (390, 130, 1)],
 "pack": [(0, 72, 0), (72, 215, 0), (287, 60, 1), (347, 60, 1), (407, 80, 1), (494, 26, 0)],
 "route": [(0, 118, 0), (118, 170, 0), (288, 95, 0), (383, 45, 1), (428, 42, 1), (470, 50, 1)],
 "call": [(0, 60, 0), (60, 175, 0), (235, 165, 0), (400, 120, 0)],
}
def text(x, y, w, h, key=None, lit=None, size=9, color=INK, bold=False, align="left", multi=False, font="Helvetica Neue"):
    o = {"type": "input" if key else "text", "left": x, "top": y, "width": w, "height": h, "fontFamily": font, "fontSize": size, "stroke": color, "textAlign": align}
    if key:
        o.update(dataSource="Form." + key, dataSourceTypeHint="text", enterable=False, borderStyle="none", fill="transparent", multiline="yes" if multi else "no", hideFocusRing=True)
        if multi: o["wordwrap"] = "normal"
    else:
        o["text"] = lit
    if bold: o["fontWeight"] = "bold"
    return o
def rect(x, y, w, h, fill, r=0):
    return {"type": "rectangle", "left": x, "top": y, "width": w, "height": h, "fill": fill, "stroke": "transparent", "borderRadius": r}
def pic(x, y, w, h):
    return {"type": "input", "left": x, "top": y, "width": w, "height": h, "dataSource": "Form.pic", "dataSourceTypeHint": "picture", "pictureFormat": "proportionalCenter", "enterable": False, "borderStyle": "none", "fill": "transparent"}
def form(name, height, objects):
    d = ROOT / name
    for o in objects.values(): o["left"] += INSET
    d.mkdir(parents=True, exist_ok=True)
    (d / "form.4DForm").write_text(json.dumps({"$4d": {"version": "1", "kind": "form"}, "windowSizingX": "fixed", "windowSizingY": "fixed", "rightMargin": 0, "bottomMargin": 0, "destination": "detailPrinter", "width": W + INSET, "height": height, "markerHeader": 0, "markerBody": height, "menuBar": "Menu Bar #1", "pages": [{"objects": {}}, {"objects": objects}]}, indent="\t", ensure_ascii=False) + "\n")
TOP = 12
head = {
 "band": rect(0, 0, W, 4, RED), "brand": text(0, 12, 200, 16, lit="S T A G E C R A F T", size=10, color=RED, bold=True),
 "number": text(323, 12, 200, 13, key="number", bold=True, align="right"), "issued": text(323, 26, 200, 13, key="issued", color=MUTED, align="right"),
 "title": text(0, 31, 330, 26, key="title", size=19, bold=True, font="Georgia"), "subtitle": text(0, 58, W, 15, key="subtitle", size=10, color=MUTED), "rule": rect(0, 76, W, 1, LINE)}
for o in head.values(): o["top"] += TOP
form("Doc_Header", 82 + TOP, head)
form("Doc_Footer", 24, {"rule": rect(0, 4, W, 1, LINE), "left": text(0, 9, 420, 12, key="left", size=7, color=MUTED), "right": text(423, 9, 100, 12, key="right", size=7, color=MUTED, align="right")})
form("Doc_Cover", 640, {"pic": pic(0, 14, W, 330), "t": text(0, 372, W, 46, key="title", size=34, bold=True, align="center", font="Georgia"),
 "s": text(0, 424, W, 20, key="strapline", size=13, color=MUTED, align="center"), "r": rect(231, 456, 61, 2, RED), "d": text(0, 470, W, 20, key="dates", size=13, color=RED, align="center")})
form("Doc_H", 30, {"t": text(0, 9, W, 18, key="text", size=12, bold=True, color=RED, font="Georgia")})
form("Doc_KV", 18, {"l": text(0, 3, 126, 13, key="label", color=MUTED), "v": text(130, 3, 393, 13, key="value")})
form("Doc_Text", 34, {"t": text(0, 4, W, 28, key="text", multi=True)})
k = {}
for i in range(4):
    x = i * 132
    k[f"b{i}"] = rect(x, 4, 127, 50, ALT, r=5)
    k[f"l{i}"] = text(x + 8, 10, 115, 12, key=f"l{i}", size=8, color=MUTED)
    k[f"v{i}"] = text(x + 8, 27, 115, 22, key=f"v{i}", size=14, bold=True)
form("Doc_KPI", 62, k)
form("Doc_Sign", 68, {"a": rect(0, 46, 230, 1, INK), "b": rect(293, 46, 230, 1, INK), "al": text(0, 50, 230, 13, key="left", size=8, color=MUTED), "bl": text(293, 50, 230, 13, key="right", size=8, color=MUTED)})
form("Doc_Spacer", 700, {"s": rect(0, 0, 1, 700, "transparent")})
for h in (190, 210, 300, 372):
    form(f"Doc_Chart_{h}", h, {"pic": pic(0, 4, W, h - 8)})
for name, cols in LAYOUTS.items():
    head, row, total = {"bg": rect(0, 1, W, 18, ALT)}, {"line": rect(0, 17, W, 1, "#F0E9DE")}, {"line": rect(0, 1, W, 1, INK)}
    for i, (x, w, r) in enumerate(cols):
        a, dx = ("right", 0) if r else ("left", 3)
        head[f"c{i}"] = text(x + dx, 4, w - dx, 13, key=f"c{i}", size=8, color=MUTED, bold=True, align=a)
        row[f"c{i}"] = text(x + dx, 3, w - dx, 13, key=f"c{i}", align=a)
        total[f"c{i}"] = text(x + dx, 3, w - dx, 13, key=f"c{i}", bold=True, align=a)
    form(f"Doc_Head_{name}", 21, head); form(f"Doc_Row_{name}", 18, row); form(f"Doc_Total_{name}", 18, total)
print("print forms written")
