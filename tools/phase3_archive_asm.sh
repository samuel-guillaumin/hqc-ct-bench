#!/bin/bash
# Phase 3, step 4: archive the assembly of the lane-selection loop of find_peaks (reed_muller.c), from the objects
# built by tools/phase3_recheck_lane.sh (~/hqc_build/repro_phase3/{v511,v511lane}). objdump -d -l, Intel syntax.
# Prints the instructions attributed to source lines FROM..TO of reed_muller.c, with their line markers.
# Usage: phase3_archive_asm.sh   (writes results/phase3/asm/*.txt)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase3/asm"; mkdir -p "$OUT"
R="$HOME/hqc_build/repro_phase3"
extract() { # name obj from to label
  local o="$R/$2"; local f="$OUT/$1.txt"
  { echo "# $5"; echo "# object: $o ($(sha256sum "$o" | cut -c1-16))"
    echo "# objdump -d -l -M intel --no-show-raw-insn, instructions attributed to reed_muller.c:$3-$4 (find_peaks, static, inlined into its caller)"
    objdump -d -l -M intel --no-show-raw-insn "$o" | awk -v a="$3" -v b="$4" '
      /^[0-9a-f]+ <.*>:$/ { print; next }
      /^[a-z_0-9]+\(\):$/ { fn = $0; next }
      /reed_muller\.c:[0-9]+/ { match($0, /reed_muller\.c:[0-9]+/); ln = substr($0, RSTART + 14, RLENGTH - 14) + 0;
                                cur = (ln >= a && ln <= b); if (cur) print fn " " $0; next }
      cur && /^ *[0-9a-f]+:/ { print }'
  } > "$f"; echo "$f"; }
extract lane_235_v511_clang-20-O1       v511/clang-20-O1.o       231 238 "HQC v5.1.1 upstream, clang-20 -O1 (B present)"
extract lane_235_v511_clang-18-Oz       v511/clang-18-Oz.o       231 238 "HQC v5.1.1 upstream, clang-18 -Oz (B present)"
extract lane_235_v511_clang-20-spec_negative v511/clang-20-spec.o 231 238 "HQC v5.1.1 upstream, clang-20 spec flags (no B)"
extract lane_236_fix_clang-20-O1        v511lane/clang-20-O1.o   231 239 "v5.1.1 + lane_ct_opaque.patch, clang-20 -O1 (B removed)"
extract lane_236_fix_clang-18-Oz        v511lane/clang-18-Oz.o   231 239 "v5.1.1 + lane_ct_opaque.patch, clang-18 -Oz (B removed)"
