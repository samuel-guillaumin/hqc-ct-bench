"""For results/phase2/repeat (and optionally the bench + phase1 runs of the same configs), list per configuration and
phase the sites that are NOT reported in every run (unstable sites).
Usage: python3 -I phase2_repeat_diff.py REPEAT_DIR [EXTRA_RUN_DIR ...]
EXTRA_RUN_DIR entries are 'LABEL=PATH_TO_TARGET_ROOT' (e.g. bench=results/phase2/bench, phase1=results/phase1/repro)."""
import os
import re
import sys


def sites(path):
    if not os.path.exists(path):
        return None
    with open(path) as f:
        next(f, None)
        return {tuple(l.rstrip("\n").split("\t")[i] for i in (0, 1, 2, 4)) for l in f if l.strip()}


def main():
    rep = sys.argv[1]
    extras = [a.split("=", 1) for a in sys.argv[2:]]
    for t in sorted(os.listdir(rep)):
        cfgs = {}
        for d in sorted(os.listdir(os.path.join(rep, t))):
            m = re.match(r"(.+)-run(\d+)$", d)
            if m:
                cfgs.setdefault(m.group(1), []).append((f"run{m.group(2)}", os.path.join(rep, t, d)))
        for cfg, runs in cfgs.items():
            for lab, root in extras:
                runs.append((lab, os.path.join(root, t, cfg)))
            print(f"=== {t} {cfg}  ({', '.join(r[0] for r in runs)})")
            for ph in ["none", "keygen", "encaps", "decaps"]:
                per = [(lab, sites(os.path.join(p, f"{ph}.agg.tsv"))) for lab, p in runs]
                per = [(l, s) for l, s in per if s is not None]
                allsites = set().union(*[s for _, s in per]) if per else set()
                stable = set.intersection(*[s for _, s in per]) if per else set()
                unstable = sorted(allsites - stable)
                print(f"  {ph}: {len(stable)} stable sites, {len(unstable)} unstable")
                for u in unstable:
                    present = [l for l, s in per if u in s]
                    print(f"    {u[0]} {u[1]} {os.path.basename(u[2])} [{u[3]}]  present in: {' '.join(present)}")


if __name__ == "__main__":
    main()
