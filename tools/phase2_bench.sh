#!/bin/bash
# Phase 2: the single command of the bench.
#   extract sources -> build every (target, compiler, option set) -> 4 Valgrind runs each -> tables.
# Configurations already complete (decaps.agg.tsv present) are kept, so an interrupted run can be resumed;
# FORCE=1 rebuilds and reruns everything.
#
# Usage: phase2_bench.sh [witness|v51-hqc1|v51-hqc3|v51-hqc5|all] [OUTROOT]
#   witness : Phase 1 targets (incl. Kyber) x 6 compilers x O0..Os, then the check against the Phase 1 table
#   v51-hqcN: HQC v5.1.0 ref and avx256, variant hqc-N, x 6 compilers x {O0..Os, spec, cmake, Oz}
#   all     : witness, v51-hqc1, v51-hqc3, v51-hqc5 (in that order, in series)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WHAT="${1:-all}"
OUTROOT="${2:-$ROOT/results/phase2/bench}"
CCS="gcc-13 gcc-14 gcc-15 gcc-16 clang-18 clang-20"
WITNESS="r4ref-2023-04-30 r4opt-2023-04-30 r4opt-2024-02-23 pqclean-hqc128 hqcv5.0.0-ref-hqc1 kyber512-4ecce06 kyber512-272125f"
LOG="$ROOT/results/phase2/bench_runs.log"
mkdir -p "$OUTROOT" "$(dirname "$LOG")"

bash "$ROOT/tools/phase2_extract_sources.sh" > /dev/null

run_one() { # TARGET CC OPTSET
  local d="$OUTROOT/$1/$2-$3"
  if [ "${FORCE:-0}" != 1 ] && { [ -f "$d/decaps.agg.tsv" ] || [ -f "$d/SKIP.txt" ]; }; then return; fi
  bash "$ROOT/tools/phase2_ct_run.sh" "$1" "$2" "$3" "$OUTROOT" >> "$LOG" 2>&1
  local rc=$?
  [ $rc = 0 ] || [ $rc = 4 ] || echo "$(date -u +%FT%TZ) rc=$rc $1 $2 $3" >> "$LOG"
}

do_witness() {
  echo "$(date -u +%FT%TZ) === witness start" >> "$LOG"
  for T in $WITNESS; do for CC in $CCS; do for O in O0 O1 O2 O3 Os; do run_one "$T" "$CC" "$O"; done; done; done
  python3 -I "$ROOT/tools/phase2_check_phase1.py" "$OUTROOT" "$ROOT/results/phase1/repro/table.md" \
    "$ROOT/results/phase2/check_phase1.md"
  echo "$(date -u +%FT%TZ) === witness end (check rc=$?)" >> "$LOG"
}

do_v51() { # N
  echo "$(date -u +%FT%TZ) === v5.1 hqc-$1 start" >> "$LOG"
  local TS="hqcv5.1-ref-hqc$1 hqcv5.1-avx-hqc$1"
  [ "$1" = 1 ] && TS="$TS hqcfix85777a69-avx-hqc1"   # control: unmerged find_peaks fix (hqc-1 only)
  for T in $TS; do
    for CC in $CCS; do for O in O0 O1 O2 O3 Os spec cmake Oz; do run_one "$T" "$CC" "$O"; done; done
  done
  echo "$(date -u +%FT%TZ) === v5.1 hqc-$1 end" >> "$LOG"
}

case "$WHAT" in
  witness) do_witness ;;
  v51-hqc1) do_v51 1 ;; v51-hqc3) do_v51 3 ;; v51-hqc5) do_v51 5 ;;
  all) do_witness; do_v51 1; do_v51 3; do_v51 5 ;;
  *) echo "usage: $0 [witness|v51-hqc1|v51-hqc3|v51-hqc5|all] [OUTROOT]"; exit 2 ;;
esac
python3 -I "$ROOT/tools/phase2_table.py" "$OUTROOT" "$ROOT/results/phase2/tables"
