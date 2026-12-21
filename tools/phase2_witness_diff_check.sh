#!/bin/bash
# Phase 2: explain the witness cells that differ between old (gcc-13, clang-18) and new (gcc-14/15/16, clang-20) compilers.
#  1. v5.0.0 ref, clang-20 only: compute_z_poly reed_solomon.c:240. Is the function the same in v5.1 ref? asm clang-18 vs clang-20.
#  2. pqclean gcc-14 -O2 (no M) and r4ref gcc-16 -O1 (vect_mul "other"): stable over re-runs, or draw-dependent?
# Usage: phase2_witness_diff_check.sh N
set -uo pipefail
N="${1:-3}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$HOME/hqc_build/src"; B="$HOME/hqc_build/bin2"
fn() { sed -n '/^static void compute_z_poly/,/^}/p' "$1"; }
echo "=== 1a. compute_z_poly: v5.0.0 ref vs v5.1.0 ref (diff; empty = identical)"
diff <(fn "$S/hqc-v5.0.0/src/ref/reed_solomon.c") <(fn "$S/hqc-v5.1.0/src/ref/reed_solomon.c") && echo "IDENTICAL"
echo "--- line numbers of compute_z_poly"
grep -n '^static void compute_z_poly' "$S/hqc-v5.0.0/src/ref/reed_solomon.c" "$S/hqc-v5.1.0/src/ref/reed_solomon.c"
echo "--- is compute_z_poly inlined / where is reed_solomon.c:240 in each binary (v5.0.0 ref, O2)"
for c in clang-18-O2 clang-20-O2; do
  echo "##### hqcv5.0.0-ref-hqc1 $c : reed_solomon.c:240"
  bash "$ROOT/tools/asm_at_line.sh" "$B/hqcv5.0.0-ref-hqc1/$c/harness" reed_solomon.c 240 10 | head -60
done
L51=$(grep -n 'z\[i\] = mask & sigma\[i\];' "$S/hqc-v5.1.0/src/ref/reed_solomon.c" | head -1 | cut -d: -f1)
echo "##### hqcv5.1-ref-hqc1 clang-20-O2 : reed_solomon.c:$L51 (same statement in v5.1)"
bash "$ROOT/tools/asm_at_line.sh" "$B/hqcv5.1-ref-hqc1/clang-20-O2/harness" reed_solomon.c "$L51" 10 | head -60
echo "=== 2. re-runs"
bash "$ROOT/tools/phase2_repeat.sh" "$N" pqclean-hqc128 gcc-14 O2 pqclean-hqc128 gcc-13 O2 r4ref-2023-04-30 gcc-16 O1 hqcv5.0.0-ref-hqc1 clang-20 O2
