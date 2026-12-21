#!/bin/bash
# Phase 2: does the set of reported sites depend on the random draw? Re-run the same (target, CC, optset) N times
# (new random keys/messages each time, same binary recipe) into results/phase2/repeat/, then list, per run,
# the aggregated sites of each phase.
# Usage: phase2_repeat.sh N TARGET CC OPTSET [TARGET CC OPTSET ...]
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase2/repeat"
N="$1"; shift
while [ $# -ge 3 ]; do
  T="$1"; CC="$2"; O="$3"; shift 3
  for i in $(seq 1 "$N"); do
    RUN_TAG="-run$i" bash "$ROOT/tools/phase2_ct_run.sh" "$T" "$CC" "$O" "$OUT" > /dev/null 2>&1
  done
  echo "=== $T $CC $O"
  for ph in none keygen encaps decaps; do
    for i in $(seq 1 "$N"); do
      f="$OUT/$T/$CC-$O-run$i/$ph.agg.tsv"
      echo "-- $ph run$i: $(tail -n +2 "$f" | cut -f1-3,5 | tr '\t' ' ' | sort | tr '\n' ';')"
    done
  done
done
