#!/bin/bash
# Phase 1, step 3: run the harness over targets x {gcc-13, clang-18} x {O0,O1,O2,O3,Os}.
# Usage: phase1_ct_matrix.sh TARGET [TARGET...]
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for T in "$@"; do
  for CC in gcc-13 clang-18; do
    for O in O0 O1 O2 O3 Os; do
      bash "$ROOT/tools/phase1_ct_run.sh" "$T" "$CC" "$O" || echo "FAILED $T $CC $O"
    done
  done
done
