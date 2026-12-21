"""Build a Lai-et-al.-style table (Table 2 of eprint 2025/2162) from the harness results.

Usage: python3 -I phase1_table.py RESULTS_DIR > table.md

Mapping of alerts (from PHASE.agg.tsv) to Lai's four columns. This mapping is OUR interpretation:
  key    : branch/memidx in a fixed-weight sampler reached from key generation, secret-key parsing
           or decryption (re-sampling of x / y from the secret seed)
  div    : any variable-latency alert (TIMECOP patch)
  error  : branch/memidx in a fixed-weight sampler reached from encryption (r1, r2, e from theta)
  mult   : branch/memidx in a multiplication routine
  other  : everything else (listed separately for manual triage)
"""
import os
import re
import sys

SAMPLER = re.compile(r"fixed_weight|random_support|set_random_fixed|write_support|single_bit_mask", re.I)
MULT = re.compile(r"mul|karatsuba|gf2x|carryless", re.I)
OPTS = ["O0", "O1", "O2", "O3", "Os"]
CCS = ["gcc-13", "clang-18"]
PHASES = ["keygen", "encaps", "decaps"]

# Lai et al., Table 2 (read as image and from pdftotext): (impl, cc) -> {column: string of 5 marks O0..Os}
LAI = {
    ("pqclean-hqc128", "gcc-13"): {"key": "ooooo", "div": "ooooo", "error": "ooooo", "mult": "ooooo"},
    ("pqclean-hqc128", "clang-18"): {"key": "oxxxx", "div": "ooooo", "error": "oxxxx", "mult": "oxxxo"},
    # "NIST R4" row = R4 reference implementation (C++/NTL), before the DaS patch
    ("r4ref-2023-04-30", "gcc-13"): {"key": "ooooo", "div": "xxxxx", "error": "ooooo", "mult": "xxxxx"},
    ("r4ref-2023-04-30", "clang-18"): {"key": "oxxxx", "div": "xxxxx", "error": "oxxxx", "mult": "xxxxx"},
    ("hqcv5.0.0-ref-hqc1", "gcc-13"): {"key": "ooooo", "div": "ooooo", "error": "ooooo", "mult": "ooooo"},
    ("hqcv5.0.0-ref-hqc1", "clang-18"): {"key": "oxxxx", "div": "ooooo", "error": "oxxxx", "mult": "oxooo"},
}


def classify(cls, fn, ctxs):
    if cls == "varlat":
        return "div"
    if cls in ("branch", "memidx"):
        if SAMPLER.search(fn):
            if "encrypt" in ctxs and not ({"sk-parse", "keygen", "decrypt"} & ctxs):
                return "error"
            if "encrypt" in ctxs:
                return "key+error"
            return "key"
        if MULT.search(fn):
            return "mult"
    return "other"


def control_sites(rdir, target, cc, opt):
    """(class, function, file:line) -> call contexts reported in the 'none' control run (no secret tainted).

    An alert is discarded only if ALL its contexts also appear in the control run at the same site:
    the same line can receive uninitialised (non-secret) data on one path and a real secret on another.
    """
    p = os.path.join(rdir, target, f"{cc}-{opt}", "none.agg.tsv")
    sites = {}
    if os.path.exists(p):
        with open(p) as f:
            next(f)
            for line in f:
                cls, fn, loc, _, ctx = line.rstrip("\n").split("\t")
                sites.setdefault((cls, fn, loc), set()).update(ctx.split(","))
    return sites


def load(rdir, target, cc, opt):
    cols = {"key": False, "div": False, "error": False, "mult": False}
    others = []
    ctrl = control_sites(rdir, target, cc, opt)
    for s, cx in ctrl.items():
        others.append(f"CONTROL(none, not secret): {s[0]} {s[1]} {os.path.basename(s[2])} [{','.join(sorted(cx))}]")
    for ph in PHASES:
        p = os.path.join(rdir, target, f"{cc}-{opt}", f"{ph}.agg.tsv")
        if not os.path.exists(p):
            return None, None
        with open(p) as f:
            next(f)
            for line in f:
                cls, fn, loc, cnt, ctx = line.rstrip("\n").split("\t")
                ctxs = set(ctx.split(","))
                if (cls, fn, loc) in ctrl and ctxs <= ctrl[(cls, fn, loc)]:
                    continue  # same site and same contexts also reported without any secret
                c = classify(cls, fn, ctxs)
                if c == "key+error":
                    cols["key"] = cols["error"] = True
                elif c == "other":
                    others.append(f"{ph}: {cls} {fn} {os.path.basename(loc.split(':')[0])}:{loc.split(':')[-1]}")
                else:
                    cols[c] = True
    return cols, others


def main():
    rdir = sys.argv[1]
    targets = sorted(d for d in os.listdir(rdir) if os.path.isdir(os.path.join(rdir, d)))
    for t in targets:
        print(f"\n### {t}\n")
        print("| Compiler | Key re-sampling | Division | Error re-sampling | Multiplication |")
        print("|---|---|---|---|---|")
        other_lines = []
        for cc in CCS:
            row = {k: "" for k in ["key", "div", "error", "mult"]}
            for opt in OPTS:
                cols, others = load(rdir, t, cc, opt)
                for k in row:
                    row[k] += "?" if cols is None else ("x" if cols[k] else "o")
                for o in others or []:
                    other_lines.append(f"{cc} -{opt} {o}")
            lai = LAI.get((t, cc))
            cells = []
            for k in ["key", "div", "error", "mult"]:
                mark = " ".join("✓" if ch == "x" else ("○" if ch == "o" else "?") for ch in row[k])
                if lai:
                    diff = "" if lai[k] == row[k] else f" **≠ Lai ({' '.join('✓' if ch == 'x' else '○' for ch in lai[k])})**"
                    mark += diff
                cells.append(mark)
            print(f"| {cc} | " + " | ".join(cells) + " |")
        print("\nColumns are -O0 -O1 -O2 -O3 -Os. ✓ = alert reported, ○ = nothing reported.")
        if other_lines:
            print("\nOther alerts (not mapped to a column, to triage):\n")
            for o in sorted(set(other_lines)):
                print(f"- {o}")


if __name__ == "__main__":
    main()
