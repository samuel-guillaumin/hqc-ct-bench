#!/bin/bash
# Phase 3: run a matrix of phase3_ct_run.sh configurations and log one line per (config, phase).
# Usage: phase3_bench.sh v511 | witness | lane | negative
#   v511     : hqcv5.1.1-avx-hqc{1,3,5} x {clang-18, clang-20} x {O1, Oz, spec}   (18 configs)
#   witness  : hqcv5.1-avx-hqc1 clang-20 Oz (positive witness for B, v5.1.0)
#   negative : hqcv5.1.1-avx-hqc1 clang-20 {O2, O3} (extra negative witnesses)
#   lane     : hqcv511lane-avx-hqc{1,3,5} x {clang-18, clang-20} x {O1, Oz, spec}  (18 configs, patched copy)
# Log: results/phase3/bench_runs.log (appended). Environment snapshot: results/phase3/env.txt
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LOG="$ROOT/results/phase3/bench_runs.log"
mkdir -p "$ROOT/results/phase3"
{ echo "date (UTC): $(date -u +%FT%TZ)"; uname -a; lscpu; for c in clang-18 clang-20; do $c --version; done; } > "$ROOT/results/phase3/env.txt"
run() { echo "# $(date -u +%FT%TZ) $*" >> "$LOG"; bash "$ROOT/tools/phase3_ct_run.sh" "$@" >> "$LOG" 2>&1; echo "# rc=$? $*" >> "$LOG"; }
case "${1:-}" in
  v511|lane)
    T=hqcv5.1.1-avx; [ "$1" = lane ] && T=hqcv511lane-avx
    for P in 1 3 5; do for CC in clang-18 clang-20; do for O in O1 Oz spec; do run "$T-hqc$P" "$CC" "$O"; done; done; done ;;
  witness)  run hqcv5.1-avx-hqc1 clang-20 Oz ;;
  negative) for O in O2 O3; do run hqcv5.1.1-avx-hqc1 clang-20 "$O"; done ;;
  *) echo "usage: $0 v511|witness|negative|lane"; exit 2 ;;
esac
