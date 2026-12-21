"""Non-regression check of the Phase 2 bench against the Phase 1 table.

Usage: python3 -I phase2_check_phase1.py BENCH_DIR PHASE1_TABLE_MD OUT_MD

Regenerates the Phase 1 table (tools/phase1_table.py, unchanged, gcc-13/clang-18 x O0..Os) from the Phase 2 bench
results and compares it, target by target, with results/phase1/repro/table.md: the rows of marks AND the list of
"other" alerts must be identical. Exit code 0 if identical for every Phase 1 target, 1 otherwise.
"""
import contextlib
import importlib.util
import io
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def sections(text):
    out, cur = {}, None
    for line in text.splitlines():
        m = re.match(r"^### (\S+)", line)
        if m:
            cur = m.group(1)
            out[cur] = []
        elif cur is not None and line.strip():
            out[cur].append(line.rstrip())
    return out


def main():
    bench, p1md, outmd = sys.argv[1:4]
    spec = importlib.util.spec_from_file_location("phase1_table", os.path.join(HERE, "phase1_table.py"))
    mod = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(mod)
    buf = io.StringIO()
    sys.argv = ["phase1_table.py", bench]
    with contextlib.redirect_stdout(buf):
        mod.main()
    new = sections(buf.getvalue())
    old = sections(open(p1md).read())
    ok_all = True
    rep = ["# Phase 2 — non-regression check against the Phase 1 table", "",
           f"Reference: `{p1md}`. Regenerated from `{bench}` with the unchanged `tools/phase1_table.py`.", ""]
    for t in sorted(old):
        if t not in new:
            rep.append(f"- **{t}: MISSING in the Phase 2 bench**")
            ok_all = False
            continue
        if old[t] == new[t]:
            rep.append(f"- {t}: identical ({len(old[t])} lines)")
        else:
            ok_all = False
            rep.append(f"- **{t}: DIFFERENT**")
            rep.append("")
            rep.append("```diff")
            o, n = set(old[t]), set(new[t])
            for line in old[t]:
                if line not in n:
                    rep.append(f"- {line}")
            for line in new[t]:
                if line not in o:
                    rep.append(f"+ {line}")
            rep.append("```")
    rep += ["", f"**Result: {'IDENTICAL' if ok_all else 'DIFFERENCES FOUND'}**"]
    with open(outmd, "w") as f:
        f.write("\n".join(rep) + "\n")
    with open(outmd.replace(".md", "_regenerated_table.md"), "w") as f:
        f.write(buf.getvalue())
    print("\n".join(rep))
    sys.exit(0 if ok_all else 1)


if __name__ == "__main__":
    main()
