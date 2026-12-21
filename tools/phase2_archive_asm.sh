#!/bin/bash
# Phase 2: archive the assembly excerpts (objdump -d -l around the source line) used as evidence in the triage.
# Usage: phase2_archive_asm.sh OUTDIR
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$1"; mkdir -p "$OUT"
A="$ROOT/tools/asm_at_line.sh"; B="$HOME/hqc_build/bin2"
ex() { # name target cfg file line ctx
  local bin="$B/$2/$3/harness"
  { echo "# binary: $bin"; sha256sum "$bin"; echo "# build: $(grep '^build:' "$ROOT/results/phase2/bench/$2/$3/build.txt" | cut -c1-400)..."
    echo "# compiler: $(grep '^compiler:' "$ROOT/results/phase2/bench/$2/$3/build.txt")"
    echo "# excerpt: $4:$5"; bash "$A" "$bin" "$4" "$5" "$6"; } > "$OUT/$1.txt"
  echo "$OUT/$1.txt"
}
ex find_peaks_188_gcc-15-spec   hqcv5.1-avx-hqc1 gcc-15-spec   reed_muller.c 188 16
ex find_peaks_188_gcc-13-spec   hqcv5.1-avx-hqc1 gcc-13-spec   reed_muller.c 188 16
ex find_peaks_188_gcc-14-cmake  hqcv5.1-avx-hqc1 gcc-14-cmake  reed_muller.c 188 16
ex find_peaks_188_clang-18-spec hqcv5.1-avx-hqc1 clang-18-spec reed_muller.c 188 16
ex find_peaks_188_clang-20-spec_negative hqcv5.1-avx-hqc1 clang-20-spec reed_muller.c 188 16
ex find_peaks_189_fix_gcc-15-spec_negative hqcfix85777a69-avx-hqc1 gcc-15-spec reed_muller.c 190 16
ex find_peaks_232_clang-20-O1   hqcv5.1-avx-hqc1 clang-20-O1   reed_muller.c 232 16
ex find_peaks_232_clang-18-Oz   hqcv5.1-avx-hqc1 clang-18-Oz   reed_muller.c 232 16
ex find_peaks_235_fix_clang-20-Oz hqcfix85777a69-avx-hqc1 clang-20-Oz reed_muller.c 235 16
ex find_peaks_235_fix_clang-18-O1 hqcfix85777a69-avx-hqc1 clang-18-O1 reed_muller.c 235 16
ex ref_write_support_156_clang-20-O2 hqcv5.1-ref-hqc1 clang-20-O2 vector.c 156 16
ex ref_write_support_144_clang-20-O3 hqcv5.1-ref-hqc1 clang-20-O3 vector.c 144 16
ex ref_carryless_118_clang-18-O1 hqcv5.1-ref-hqc1 clang-18-O1 gf.c 118 16
ex ref_find_peaks_155_gcc-15-O0 hqcv5.1-ref-hqc1 gcc-15-O0 reed_muller.c 155 16
ex ref_find_peaks_155_gcc-14-Os hqcv5.1-ref-hqc1 gcc-14-Os reed_muller.c 155 16
ex avx_support1_108_gcc-15-spec hqcv5.1-avx-hqc1 gcc-15-spec vector.c 108 16
ex avx_support1_93_gcc-15-spec  hqcv5.1-avx-hqc1 gcc-15-spec vector.c 93 16
