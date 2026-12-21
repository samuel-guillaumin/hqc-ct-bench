#!/bin/bash
# Phase 2, step 1: wall-clock duration of each Phase 1 configuration (build + 4 Valgrind runs),
# estimated from file modification times: build.txt (written first) -> decaps.agg.tsv (written last).
# Read-only. Usage: phase2_phase1_durations.sh
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
R="$ROOT/results/phase1/repro"
printf 'target\tconfig\tseconds\n'
for d in "$R"/*/*/; do
  [ -f "$d/build.txt" ] && [ -f "$d/decaps.agg.tsv" ] || continue
  t0=$(stat -c %Y "$d/build.txt"); t1=$(stat -c %Y "$d/decaps.agg.tsv")
  printf '%s\t%s\t%s\n' "$(basename "$(dirname "$d")")" "$(basename "$d")" "$((t1 - t0))"
done
