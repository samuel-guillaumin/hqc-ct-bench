#!/bin/bash
# Phase 1, step 2: validate the patched Valgrind on a minimal program (positive and negative controls).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase1/tooling/selftest"
B="$HOME/hqc_build/selftest"
VP="$HOME/opt/valgrind-3.22.0-varlat"
mkdir -p "$OUT" "$B"
CC=gcc-13; CFLAGS="-O2 -g -std=c99"
# Build against the patched memcheck.h (defines VALGRIND_ENABLE_TIMECOP_MODE).
CMD="$CC $CFLAGS -I$VP/include -o $B/varlat_selftest $ROOT/tools/selftest/varlat_selftest.c"
echo "build: $CMD" | tee "$OUT/README.txt"
$CMD
echo "--- objdump of do_div" >> "$OUT/README.txt"
objdump -d --no-show-raw-insn "$B/varlat_selftest" | awk '/<do_div>:/,/ret/' | tee -a "$OUT/README.txt"
for vg in patched distro; do
  if [ $vg = patched ]; then V="$VP/bin/valgrind"; else V=/usr/bin/valgrind; fi
  for mode in div public branch; do
    f="$OUT/${vg}_${mode}.txt"
    echo "\$ $V --tool=memcheck --error-exitcode=1 $B/varlat_selftest $mode 17669" > "$f"
    "$V" --tool=memcheck --error-exitcode=1 "$B/varlat_selftest" "$mode" 17669 >> "$f" 2>&1
    echo "exit=$?" >> "$f"
    printf '%-8s %-7s exit=%s  %s\n' "$vg" "$mode" "$(tail -1 "$f" | cut -d= -f2)" \
      "$(grep -o -E 'Variable-latency instruction operand[^\n]*|Conditional jump[^\n]*' "$f" | head -1)"
  done
done | tee "$OUT/summary.txt"
