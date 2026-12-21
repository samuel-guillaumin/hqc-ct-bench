#!/usr/bin/env python3
"""Phase 2: render tables/table.md as one SVG image (stdlib only, no matplotlib).

Usage: phase2_table_svg.py TABLE_MD OUT_SVG [TARGET_SUBSTRING ...]
Only sections whose target name contains one of the substrings are drawn (default: all).
Cell colour: red = leak category other than S, amber = S only, grey = nothing / skip, purple border = !m.
"""
import re
import sys
from html import escape

src, out = sys.argv[1], sys.argv[2]
keep = sys.argv[3:]

sections = []  # (target, header, rows)
cur = None
for line in open(src, encoding="utf-8"):
    line = line.rstrip("\n")
    m = re.match(r"^## (\S+)", line)
    if m:
        cur = [m.group(1), None, []]
        sections.append(cur)
        continue
    if cur is None or not line.startswith("|") or line.startswith("|---"):
        continue
    cells = [c.strip() for c in line.strip("|").split("|")]
    if cur[1] is None:
        cur[1] = cells
    else:
        cur[2].append(cells)
if keep:
    sections = [s for s in sections if any(k in s[0] for k in keep)]

CW, CH, LW, TH, GAP = 78, 26, 90, 30, 22


def colour(v):
    core = v.replace("!m", "").strip()
    if core in ("skip", "?", "", "·") or core == "·":
        return "#e8e8e8"
    if core == "FAIL":
        return "#555555"
    toks = core.split()
    if any(t not in ("S",) for t in toks):
        return "#f4a6a6"
    return "#fbe3a6"


y = 40
parts = []
width = 0
for target, header, rows in sections:
    parts.append(f'<text x="10" y="{y}" font-size="15" font-weight="bold">{escape(target)}</text>')
    y += 10
    for j, h in enumerate(header):
        x = 10 + (LW if j else 0) + max(j - 1, 0) * CW
        w = LW if j == 0 else CW
        parts.append(f'<text x="{x + w / 2}" y="{y + 18}" font-size="12" text-anchor="middle" font-weight="bold">{escape(h)}</text>')
    y += TH
    for r in rows:
        for j, v in enumerate(r):
            x = 10 + (LW if j else 0) + max(j - 1, 0) * CW
            w = LW if j == 0 else CW
            if j == 0:
                parts.append(f'<text x="{x + 4}" y="{y + 17}" font-size="12">{escape(v)}</text>')
                continue
            stroke = ' stroke="#7b2fbe" stroke-width="3"' if "!m" in v else ' stroke="#ffffff"'
            parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{CH}" fill="{colour(v)}"{stroke}/>')
            parts.append(f'<text x="{x + w / 2}" y="{y + 17}" font-size="12" text-anchor="middle">{escape(v)}</text>')
        width = max(width, 10 + LW + (len(r) - 1) * CW + 10)
        y += CH
    y += GAP + 10

legend = ("red: leak category other than S (R decoder, E/K samplers, M mult, D div, C compare, O other) · "
          "amber: S only (SampleSupport1, spec-sanctioned) · grey: nothing / skip · purple border: !m (decaps wrong)")
parts.append(f'<text x="10" y="{y}" font-size="11">{escape(legend)}</text>')
y += 20
width = max(width, 900)
svg = (f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{y}" font-family="sans-serif">'
       f'<rect width="100%" height="100%" fill="#ffffff"/>'
       f'<text x="10" y="20" font-size="13">Phase 2 — CT-grind/TIMECOP sites after the none-control filter (source: {escape(src.split("/")[-1])})</text>'
       + "".join(parts) + "</svg>")
open(out, "w", encoding="utf-8").write(svg)
print("wrote", out)
