#!/usr/bin/env python3
"""Phase 3 figures (SVG, no dependency).
fig1_b_matrix.svg : finding B per configuration, upstream v5.1.1 vs patched copy, from results/phase3/table.txt
fig2_bisect.svg   : conditional-jump count vs LLVM pass index, from results/phase3/root-cause/bisect_*.txt
Usage: python3 tools/phase3_figures.py   (run from the repository root)
"""
import os, re, html

R = "results/phase3"
OUT = os.path.join(R, "figures")
os.makedirs(OUT, exist_ok=True)

# ---------- figure 1 ----------
rows = {}
for line in open(os.path.join(R, "table.txt")):
    f = line.split()
    if len(f) < 4 or not f[0].startswith("hqcv5"):
        continue
    tgt, cfg, b, cnt = f[0], f[1], f[2], f[3]
    rows[(tgt, cfg)] = (b, cnt)
cfgs = ["clang-18-O1", "clang-18-Oz", "clang-18-spec", "clang-20-O1", "clang-20-Oz", "clang-20-spec"]
tgts = [("hqcv5.1.1-avx-hqc1", "v5.1.1 hqc-1"), ("hqcv5.1.1-avx-hqc3", "v5.1.1 hqc-3"), ("hqcv5.1.1-avx-hqc5", "v5.1.1 hqc-5"),
        ("hqcv511lane-avx-hqc1", "patched hqc-1"), ("hqcv511lane-avx-hqc3", "patched hqc-3"), ("hqcv511lane-avx-hqc5", "patched hqc-5")]
cw, ch, x0, y0 = 110, 34, 150, 70
W, H = x0 + cw * len(cfgs) + 20, y0 + ch * len(tgts) + 70
s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W}" height="{H}" font-family="DejaVu Sans, Arial, sans-serif" font-size="13">',
     f'<rect width="{W}" height="{H}" fill="white"/>',
     f'<text x="10" y="24" font-size="15" font-weight="bold">Finding B: Valgrind alerts at reed_muller.c:235 (decaps)</text>',
     f'<text x="10" y="44" font-size="12" fill="#444">number = alerts per decapsulation (16 x n1); "0" = no alert; source: results/phase3/table.txt</text>']
for j, c in enumerate(cfgs):
    s.append(f'<text x="{x0 + j*cw + cw/2}" y="{y0 - 8}" text-anchor="middle" font-size="12">{c}</text>')
for i, (t, label) in enumerate(tgts):
    y = y0 + i * ch
    s.append(f'<text x="{x0 - 8}" y="{y + ch/2 + 4}" text-anchor="end">{label}</text>')
    for j, c in enumerate(cfgs):
        b, cnt = rows.get((t, c), ("?", "?"))
        leak = b.startswith("reed_muller")
        fill = "#d9534f" if leak else ("#5cb85c" if b == "none" else "#cccccc")
        s.append(f'<rect x="{x0 + j*cw + 2}" y="{y + 2}" width="{cw - 4}" height="{ch - 4}" fill="{fill}" rx="3"/>')
        s.append(f'<text x="{x0 + j*cw + cw/2}" y="{y + ch/2 + 4}" text-anchor="middle" fill="white" font-weight="bold">{html.escape(cnt)}</text>')
yl = y0 + ch * len(tgts) + 25
s.append(f'<rect x="10" y="{yl - 12}" width="14" height="14" fill="#d9534f"/><text x="30" y="{yl}">secret-dependent branch reported</text>')
s.append(f'<rect x="300" y="{yl - 12}" width="14" height="14" fill="#5cb85c"/><text x="320" y="{yl}">no alert (taint reaches outputs: positive control OK)</text>')
s.append('</svg>')
open(os.path.join(OUT, "fig1_b_matrix.svg"), "w").write("\n".join(s))

# ---------- figure 2 ----------
series = []
for name in ["clang-18_O1", "clang-20_O1", "clang-18_Oz", "clang-20_Oz"]:
    p = os.path.join(R, "root-cause", f"bisect_{name}.txt")
    # the bisect file only lists the change points ("N jcc pass"); rebuild a step function up to the last pass
    chg, conv, total = [], None, None
    for line in open(p):
        m = re.match(r"passes reported by opt-bisect:\s*(\d+)", line)
        if m:
            total = int(m.group(1))
        m = re.match(r"\s*(\d+)\s+(\d+)\s+\((.*?)\)\s*(.*)", line)
        if m:
            n, j = int(m.group(1)), int(m.group(2))
            chg.append((n, j))
            if "cmov Conversion" in m.group(4):
                conv = n
    pts = []
    for i, (n, j) in enumerate(chg):
        if i:
            pts.append((n, chg[i - 1][1]))
        pts.append((n, j))
    pts.append((total, chg[-1][1]))
    series.append((name.replace("_", " -"), pts, conv))
W2, H2, L, B, T = 760, 360, 60, 300, 60
maxn = max(n for _, pts, _ in series for n, _ in pts) + 5
colors = ["#1f77b4", "#ff7f0e", "#2ca02c", "#9467bd"]
def X(n): return L + (W2 - L - 20) * n / maxn
def Y(j, k): return B - (B - T) * j / 3.2 - k * 3
s = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{W2}" height="{H2}" font-family="DejaVu Sans, Arial, sans-serif" font-size="12">',
     f'<rect width="{W2}" height="{H2}" fill="white"/>',
     '<text x="10" y="22" font-size="15" font-weight="bold">Finding B: conditional jumps in lane_select vs. LLVM pass index (-opt-bisect-limit)</text>',
     '<text x="10" y="40" fill="#444">1 = loop test only; 2 = loop test + secret-dependent branch. Marker = "X86 cmov Conversion" pass.</text>',
     f'<line x1="{L}" y1="{B}" x2="{W2-20}" y2="{B}" stroke="black"/><line x1="{L}" y1="{B}" x2="{L}" y2="{T-10}" stroke="black"/>']
for j in (0, 1, 2):
    s.append(f'<text x="{L-8}" y="{Y(j,0)+4}" text-anchor="end">{j}</text><line x1="{L}" y1="{Y(j,0)}" x2="{W2-20}" y2="{Y(j,0)}" stroke="#eee"/>')
for n in range(0, maxn, 20):
    s.append(f'<text x="{X(n)}" y="{B+16}" text-anchor="middle">{n}</text>')
s.append(f'<text x="{(L+W2)/2}" y="{B+34}" text-anchor="middle">pass index N (passes 1..N run)</text>')
for k, (name, pts, conv) in enumerate(series):
    d = " ".join(f"{'M' if i == 0 else 'L'}{X(n):.1f},{Y(j,k):.1f}" for i, (n, j) in enumerate(pts))
    s.append(f'<path d="{d}" fill="none" stroke="{colors[k]}" stroke-width="2"/>')
    if conv is not None:
        s.append(f'<circle cx="{X(conv):.1f}" cy="{Y(2,k):.1f}" r="4" fill="{colors[k]}"/>')
    s.append(f'<rect x="{L+15}" y="{T + 22 + 16*k}" width="12" height="3" fill="{colors[k]}"/><text x="{L+32}" y="{T + 27 + 16*k}">{name} (cmov conversion = pass {conv})</text>')
s.append('</svg>')
open(os.path.join(OUT, "fig2_bisect.svg"), "w").write("\n".join(s))
print("wrote", os.listdir(OUT))
