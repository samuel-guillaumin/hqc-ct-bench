#!/bin/bash
# Phase 2, step 2: run the Phase 1 self-test (tools/selftest/varlat_selftest.c) with each compiler of the bench.
# Expected with the PATCHED Valgrind: div -> varlat report (exit 1), public -> nothing (exit 0), branch -> report (exit 1).
# Usage: phase2_selftest.sh CC [CC...]   (CC: gcc-13 gcc-14 gcc-15 gcc-16 clang-18 clang-20)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase2/compilers/selftest"
B="$HOME/hqc_build/selftest2"
VP="$HOME/opt/valgrind-3.22.0-varlat"
mkdir -p "$OUT" "$B"
ccpath() { case "$1" in gcc-15) echo "$HOME/opt/gcc-15.2.0/bin/gcc-15";; gcc-16) echo "$HOME/opt/gcc-16.2.0/bin/gcc-16";; *) echo "$1";; esac; }
for CC in "$@"; do
  C="$(ccpath "$CC")"
  BIN="$B/varlat_selftest_$CC"; f="$OUT/$CC.txt"
  CMD="$C -O2 -g -std=c99 -I$VP/include -o $BIN $ROOT/tools/selftest/varlat_selftest.c"
  { echo "compiler: $($C --version | head -1)"; echo "build: $CMD"; } > "$f"
  if ! $CMD >> "$f" 2>&1; then echo "$CC BUILD FAILED" | tee -a "$f"; continue; fi
  ndiv=$(objdump -d --no-show-raw-insn "$BIN" | awk '/<do_div>:/,/ret/' | grep -cE '\sdiv')
  echo "div instructions in do_div: $ndiv" >> "$f"
  res=""
  for mode in div public branch; do
    "$VP/bin/valgrind" --tool=memcheck --error-exitcode=1 "$BIN" "$mode" 17669 > "$f.$mode.log" 2>&1
    e=$?
    kind=$(grep -oE 'Variable-latency instruction operand|Conditional jump or move' "$f.$mode.log" | head -1)
    res="$res $mode:exit=$e(${kind:-none})"
  done
  exp_ok=no
  case "$res" in *"div:exit=1(Variable-latency"*"public:exit=0(none)"*"branch:exit=1(Conditional"*) exp_ok=yes;; esac
  echo "result:$res  div_in_asm=$ndiv  as_expected=$exp_ok" >> "$f"
  printf '%-9s%s  div_in_asm=%s  as_expected=%s\n' "$CC" "$res" "$ndiv" "$exp_ok"
done | tee -a "$OUT/summary.txt"
