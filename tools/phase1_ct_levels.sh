#!/bin/bash
# Run one target with one compiler at all five -O levels.  Usage: phase1_ct_levels.sh TARGET CC
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for O in O0 O1 O2 O3 Os; do
  bash "$ROOT/tools/phase1_ct_run.sh" "$1" "$2" "$O" || echo "FAILED $1 $2 $O"
done
