"""Summarize a Memcheck XML report produced by the ctgrind/TIMECOP harness.

Usage: python3 -I vg_summarize.py REPORT.xml [SRC_ROOT]

Each Memcheck error is classified as:
  branch  : UninitCondition  -> a conditional jump/move depends on a secret
  varlat  : UninitValue whose text says "Variable-latency instruction operand" (TIMECOP patch: div etc.)
  memidx  : UninitValue "Use of uninitialised value of size N" -> a secret used as an address (memory index)
  other   : anything else (syscall params, invalid reads, ...)
For each error, the reported location is the first stack frame whose file lies under SRC_ROOT
(the third-party sources), falling back to the top frame. Output is TSV, one line per error.
"""
import sys
import xml.etree.ElementTree as ET


def classify(kind, what):
    if kind == "UninitCondition":
        return "branch"
    if kind == "UninitValue":
        if "Variable-latency" in what:
            return "varlat"
        return "memidx"
    return "other"


def main():
    path = sys.argv[1]
    src_root = sys.argv[2] if len(sys.argv) > 2 else ""
    root = ET.parse(path).getroot()
    counts = {}
    for c in root.iter("pair"):
        uid = c.findtext("unique")
        if uid is not None:
            counts[uid] = int(c.findtext("count") or "1")
    rows = []
    for err in root.iter("error"):
        kind = err.findtext("kind") or ""
        what = err.findtext("what") or (err.find("xwhat").findtext("text") if err.find("xwhat") is not None else "")
        frames = []
        stack = err.find("stack")
        if stack is not None:
            for fr in stack.findall("frame"):
                frames.append((fr.findtext("fn") or "?", fr.findtext("dir") or "", fr.findtext("file") or "", fr.findtext("line") or ""))
        loc = None
        for fn, d, f, ln in frames:
            if src_root and d.startswith(src_root):
                loc = (fn, f, ln)
                break
        if loc is None and frames:
            loc = (frames[0][0], frames[0][2], frames[0][3])
        chain = " < ".join(fr[0] for fr in frames[:8])
        uid = err.findtext("unique")
        rows.append((classify(kind, what), loc[0] if loc else "?", f"{loc[1]}:{loc[2]}" if loc else "?",
                     counts.get(uid, 1), what.strip(), chain))
    if "--agg" in sys.argv:
        # One line per (class, function, file:line), with total count and call contexts.
        agg = {}
        for cls, fn, loc, cnt, what, chain in rows:
            key = (cls, fn, loc)
            a = agg.setdefault(key, [0, set()])
            a[0] += cnt
            a[1].add(context(chain))
        print("class\tfunction\tfile:line\ttotal_count\tcontexts")
        for (cls, fn, loc), (cnt, ctxs) in sorted(agg.items()):
            print(f"{cls}\t{fn}\t{loc}\t{cnt}\t{','.join(sorted(ctxs))}")
        return
    print("class\tfunction\tfile:line\tcount\twhat\tstack")
    for r in sorted(rows):
        print("\t".join(str(x) for x in r))


def context(chain):
    """Coarse call context from the stack (innermost first), to tell key re-sampling from error re-sampling."""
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


if __name__ == "__main__":
    main()
