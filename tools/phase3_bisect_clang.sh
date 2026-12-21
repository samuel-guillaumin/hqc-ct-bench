#!/bin/bash
# Phase 3, root cause of finding B: which LLVM pass turns the lane mask into a branch?
# Linear scan over -mllvm -opt-bisect-limit=N (N = number of optimisation passes allowed to run) on the minimal
# reproducer tools/phase3/repro/lane_select.c; counts conditional jumps in the object for each N and reports the
# passes at which the count changes. Then dumps the LLVM IR just before / after the first pass that adds the jump.
# Usage: phase3_bisect_clang.sh CC OPT   (e.g. clang-20 O1)  -> results/phase3/root-cause/bisect_<cc>_<opt>.txt
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CC="$1"; O="$2"
SRC="$ROOT/tools/phase3/repro/lane_select.c"
W="$HOME/hqc_build/bisect/$CC-$O"; mkdir -p "$W"
OUTD="$ROOT/results/phase3/root-cause"; mkdir -p "$OUTD"
OUT="$OUTD/bisect_${CC}_${O}.txt"
F="-std=c99 -$O -mavx -mavx2 -mbmi -mpclmul"
jcc() { objdump -d --no-show-raw-insn -M intel "$1" | awk '/\tj[a-z]+ / && !/\tjmp /{n++} END{print n+0}'; }
{
  echo "date (UTC): $(date -u +%FT%TZ)"
  echo "compiler: $($CC --version | head -1)"
  echo "command: $CC $F -mllvm -opt-bisect-limit=N -c lane_select.c"
  "$CC" $F -mllvm -opt-bisect-limit=-1 -c "$SRC" -o "$W/all.o" 2> "$W/passes.txt"
  T=$(grep -c 'BISECT: running pass' "$W/passes.txt")
  echo "passes reported by opt-bisect: $T ; jcc with all passes: $(jcc "$W/all.o")"
  echo
  echo "N  jcc  pass(N)"
  prev=-1
  for ((N=0; N<=T; N++)); do
    "$CC" $F -mllvm -opt-bisect-limit=$N -c "$SRC" -o "$W/n.o" 2>/dev/null
    j=$(jcc "$W/n.o")
    if [ "$j" != "$prev" ]; then
      p=""; [ "$N" -gt 0 ] && p=$(grep 'BISECT: running pass' "$W/passes.txt" | sed -n "${N}p" | sed 's/BISECT: running pass //')
      echo "$N  $j  ${p:-(none: N=0)}"
      prev=$j
    fi
  done
} > "$OUT" 2>&1
echo "$OUT"
