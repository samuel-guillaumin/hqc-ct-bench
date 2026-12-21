#!/bin/bash
# Phase 2, step 1: read-only collection of what defines the "official" build options of HQC v5.1.
#  (a) text of the v5.1 specification, with page numbers, around every mention of compiler / options / platform;
#  (b) every CMake file of tag v5.1.0 (git show from the clone: impls/ is not modified, no checkout).
# Usage: phase2_read_options.sh OUTDIR
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$1"; mkdir -p "$OUT"
PDF="$ROOT/docs/sources/hqc_specifications_v5.1.pdf"
V51=06567ccbad10580d78dd7863b15d23f41076d57f
G="git -C $ROOT/impls/hqc-official"

# (a) specification
pdfinfo "$PDF" > "$OUT/spec_pdfinfo.txt"
sha256sum "$PDF" >> "$OUT/spec_pdfinfo.txt"
pdftotext -layout "$PDF" "$OUT/spec_v5.1.txt"
# one line per hit: page number (form-feed count) + line number + text
awk 'BEGIN{pg=1} { if (tolower($0) ~ /gcc|clang|compil|funroll|-o3|-mavx|pclmul|-std=|constant.time|constant-time|platform|intel|amd|ryzen|xeon|benchmark|cycles/) printf "p%-3d l%-6d %s\n", pg, NR, $0; pg+=gsub(/\f/,"&") }' \
  "$OUT/spec_v5.1.txt" > "$OUT/spec_hits.txt"
echo "spec: $(grep -E '^Pages' "$OUT/spec_pdfinfo.txt"), $(wc -l < "$OUT/spec_hits.txt") hits"

# (b) CMake files of v5.1.0
$G rev-parse "v5.1.0^{commit}" > "$OUT/v5.1_commit.txt"
$G ls-tree -r --name-only $V51 > "$OUT/v5.1_tree.txt"
grep -iE 'cmake|makefile|\.sh$|toolchain' "$OUT/v5.1_tree.txt" > "$OUT/v5.1_buildfiles.txt" || true
: > "$OUT/v5.1_cmake_all.txt"
while read -r f; do
  { echo "=================== $f"; $G show "$V51:$f"; } >> "$OUT/v5.1_cmake_all.txt"
done < "$OUT/v5.1_buildfiles.txt"
echo "build files: $(wc -l < "$OUT/v5.1_buildfiles.txt")"
cat "$OUT/v5.1_buildfiles.txt"
