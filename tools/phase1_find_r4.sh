#!/bin/bash
# Phase 1, step 1: locate the '% (PARAM_N - i)' reduction (Schroeder et al.) in archived HQC submissions.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
Z="$ROOT/impls/hqc-archive-submissions/archive_submissions.zip"
for v in 2021-06-06 2023-04-30 2024-02-23; do
  echo "### hqc-submission_$v.zip : vector.c lines with '%' or reduce/barrett"
  python3 -I "$ROOT/tools/zip_grep.py" "$Z" "hqc-submission_$v.zip" "vector.c" '%[^d]|PARAM_N - i|barrett|reduce\(' \
    | grep -v -E '\.(html|js|css)' | grep -i -E 'hqc-128' | head -40
done
echo "### directory layout of hqc-submission_2023-04-30.zip (vector.c and Makefiles)"
grep -E '^hqc-submission_2023-04-30\.zip!/' "$ROOT/results/phase1/archive_submissions_list.txt" | grep -E 'vector\.c|Makefile' | grep -i hqc-128
