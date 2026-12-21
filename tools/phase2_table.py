"""Phase 2 summary tables and per-configuration site files, from the harness results.

Usage: python3 -I phase2_table.py BENCH_DIR OUT_DIR [TARGET ...]

For every TARGET/CC-OPTSET directory of BENCH_DIR:
  - reads PHASE.tsv (one line per Memcheck error, with the call chain) for keygen/encaps/decaps/none;
  - drops an alert only if the 'none' control run reports the same (class, function, file:line) in the same
    coarse contexts (rule of Phase 1, which compares contexts and not only the site);
  - pre-classifies each remaining site into a category (automatic, to be confirmed by manual triage):
        S  spec-sanctioned rejection sampling: SampleSupport1 (vect_generate_random_support1 in the chain)
        D  variable-latency instruction (div) on a secret
        K  key sampler (fixed weight) reached from keygen / sk parsing / decrypt (Lai's "key" column)
        E  error sampler reached from encrypt (Lai's "error" column)
        M  multiplication (mul / karatsuba / gf2x / carryless)
        R  decoder (Reed-Muller, Reed-Solomon, find_peaks, compute_*, gf_*)
        C  KEM comparison / selection (vect_compare, crypto_kem_dec, hqc_kem_decaps*)
        O  other
  - writes OUT_DIR/sites/TARGET/CC-OPTSET.tsv (category, class, function, file:line, contexts, count, chain sample).
Then writes OUT_DIR/table.md (target x compiler x option set, cell = sorted set of categories) and
OUT_DIR/sites_pivot.tsv (each site -> the configurations that report it), the input of the GCC 13..16 comparison.
"""
import os
import re
import sys

PHASES = ["keygen", "encaps", "decaps"]
CCS = ["gcc-13", "gcc-14", "gcc-15", "gcc-16", "clang-18", "clang-20"]
OPTSETS = ["O0", "O1", "O2", "O3", "Os", "Oz", "spec", "cmake"]
SUPPORT1 = re.compile(r"generate_random_support1")
SAMPLER = re.compile(r"fixed_weight|random_support|set_random_fixed|write_support|single_bit_mask", re.I)
MULT = re.compile(r"mul|karatsuba|gf2x|carryless", re.I)
DECODER = re.compile(r"reed_muller|reed_solomon|find_peaks|compute_|hadamard|expand_and_sum|gf_|decode|fft", re.I)
KEMCMP = re.compile(r"vect_compare|crypto_kem_dec|hqc_kem_decaps", re.I)


def context(chain):
    c = chain.lower()
    if "secret_key_from_string" in c:
        return "sk-parse"
    if "encrypt" in c:
        return "encrypt"
    if "decrypt" in c:
        return "decrypt"
    if "keygen" in c or "keypair" in c:
        return "keygen"
    return "other"


def category(cls, fn, loc, chain, ctx):
    if cls == "varlat":
        return "D"
    if SUPPORT1.search(chain):
        return "S"
    if cls in ("branch", "memidx"):
        if SAMPLER.search(fn) or SAMPLER.search(chain.split(" < ")[0]):
            return "E" if ctx == "encrypt" else "K"
        if MULT.search(fn):
            return "M"
        if DECODER.search(fn) or DECODER.search(loc):
            return "R"
        if KEMCMP.search(fn):
            return "C"
    return "O"


def read_rows(path):
    rows = []
    if not os.path.exists(path):
        return None
    with open(path) as f:
        next(f, None)
        for line in f:
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 6:
                continue
            cls, fn, loc, cnt, what, chain = parts[:6]
            rows.append((cls, fn, loc, int(cnt), chain))
    return rows


def config_sites(cdir):
    """Returns (status, {site_key: info}) for one configuration directory."""
    if os.path.exists(os.path.join(cdir, "SKIP.txt")):
        return "skip", {}
    b = os.path.join(cdir, "build.txt")
    if os.path.exists(b) and "BUILD FAILED" in open(b, errors="replace").read():
        return "fail", {}
    ctrl = {}
    none_rows = read_rows(os.path.join(cdir, "none.tsv"))
    if none_rows is None:
        return "missing", {}
    for cls, fn, loc, cnt, chain in none_rows:
        ctrl.setdefault((cls, fn, loc), set()).add(context(chain))
    sites = {}
    for ph in PHASES:
        rows = read_rows(os.path.join(cdir, f"{ph}.tsv"))
        if rows is None:
            return "missing", {}
        agg = {}
        for cls, fn, loc, cnt, chain in rows:
            a = agg.setdefault((cls, fn, loc), [0, set(), chain])
            a[0] += cnt
            a[1].add(context(chain))
        for (cls, fn, loc), (cnt, ctxs, chain) in agg.items():
            if (cls, fn, loc) in ctrl and ctxs <= ctrl[(cls, fn, loc)]:
                continue
            for ctx in ctxs:
                cat = category(cls, fn, loc, chain, ctx)
                key = (cat, cls, fn, os.path.basename(loc.split(":")[0]) + ":" + loc.split(":")[-1])
                s = sites.setdefault(key, {"phases": set(), "ctx": set(), "count": 0, "chain": chain})
                s["phases"].add(ph)
                s["ctx"].add(ctx)
                s["count"] += cnt
    return "ok", sites


def stdout_info(cdir):
    out = []
    for ph in ["none"] + PHASES:
        p = os.path.join(cdir, f"{ph}.stdout")
        if os.path.exists(p):
            t = open(p, errors="replace").read()
            m = re.search(r"shared_secrets_match=(\d)", t)
            out.append(m.group(1) if m else "?")
    return "".join(out)


def main():
    bench, outd = sys.argv[1], sys.argv[2]
    only = sys.argv[3:]
    targets = sorted(d for d in os.listdir(bench) if os.path.isdir(os.path.join(bench, d)) and (not only or d in only))
    os.makedirs(os.path.join(outd, "sites"), exist_ok=True)
    pivot = {}
    lines = ["# Phase 2 — summary table (generated by tools/phase2_table.py)", "",
             "Cell = categories of the sites still reported after the `none` control filter:",
             "S spec-sanctioned rejection (SampleSupport1) · D div on secret · K key sampler · E error sampler · "
             "M multiplication · R decoder (RM/RS) · C KEM compare/select · O other · `·` nothing · "
             "`skip` not applicable · `FAIL` build failed · `?` not run.",
             "A `!m` suffix means shared_secrets_match was not 1 in every mode (functional problem, see stdout).", ""]
    for t in targets:
        tdir = os.path.join(bench, t)
        cfgs = sorted(os.listdir(tdir))
        used_opts = [o for o in OPTSETS if any(c.endswith("-" + o) for c in cfgs)]
        lines += [f"## {t}", "", "| compiler | " + " | ".join(used_opts) + " |", "|---" * (len(used_opts) + 1) + "|"]
        os.makedirs(os.path.join(outd, "sites", t), exist_ok=True)
        for cc in CCS:
            if not any(c.startswith(cc + "-") for c in cfgs):
                continue
            cells = []
            for o in used_opts:
                cdir = os.path.join(tdir, f"{cc}-{o}")
                if not os.path.isdir(cdir):
                    cells.append("?")
                    continue
                status, sites = config_sites(cdir)
                if status != "ok":
                    cells.append({"skip": "skip", "fail": "FAIL", "missing": "?"}[status])
                    continue
                cats = sorted({k[0] for k in sites})
                m = stdout_info(cdir)
                cell = " ".join(cats) if cats else "·"
                if m and set(m) != {"1"}:
                    cell += " !m"
                cells.append(cell)
                with open(os.path.join(outd, "sites", t, f"{cc}-{o}.tsv"), "w") as f:
                    f.write("category\tclass\tfunction\tfile:line\tphases\tcontexts\tcount\tchain_sample\n")
                    for k in sorted(sites):
                        s = sites[k]
                        f.write(f"{k[0]}\t{k[1]}\t{k[2]}\t{k[3]}\t{','.join(sorted(s['phases']))}\t"
                                f"{','.join(sorted(s['ctx']))}\t{s['count']}\t{s['chain']}\n")
                        pivot.setdefault((t,) + k, []).append(f"{cc}-{o}")
            lines.append(f"| {cc} | " + " | ".join(cells) + " |")
        lines.append("")
    with open(os.path.join(outd, "table.md"), "w") as f:
        f.write("\n".join(lines) + "\n")
    with open(os.path.join(outd, "sites_pivot.tsv"), "w") as f:
        f.write("target\tcategory\tclass\tfunction\tfile:line\tn_configs\tconfigs\n")
        for k in sorted(pivot):
            f.write("\t".join(k) + f"\t{len(pivot[k])}\t{' '.join(pivot[k])}\n")
    print(f"wrote {outd}/table.md, {outd}/sites_pivot.tsv, {outd}/sites/")


if __name__ == "__main__":
    main()
