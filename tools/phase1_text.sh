#!/bin/bash
# Phase 1, step 4: extract the text of the papers to read (pdftotext, one file per paper, page breaks = form feed)
# and print where each section heading starts.  Usage: phase1_text.sh OUTDIR
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$1"; mkdir -p "$OUT"
for p in 2026-2653 2026-693 2025-2162; do
  pdftotext -layout "$ROOT/docs/sources/$p.pdf" "$OUT/$p.txt"
  echo "== $p: $(pdfinfo "$ROOT/docs/sources/$p.pdf" | grep -E '^Pages' ) ; $(wc -l < "$OUT/$p.txt") lines"
  # page number of each numbered heading / appendix heading
  awk 'BEGIN{pg=1} { n=gsub(/\f/,"&"); if ($0 ~ /^ *([0-9]+(\.[0-9]+)*|[A-J](\.[0-9]+)*) +[A-Z][A-Za-z]/ && length($0) < 90) printf "p%-3d l%-5d %s\n", pg, NR, $0; pg+=n }' "$OUT/$p.txt" | sed 's/  */ /g'
done
