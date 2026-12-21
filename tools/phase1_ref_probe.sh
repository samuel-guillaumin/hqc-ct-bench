#!/bin/bash
# Phase 1, R4 C++ reference: record NTL/GMP and C++ compiler versions, extract the two R4 reference
# implementations (hqc-128) into ~/hqc_build/src, and list their layout.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$HOME/hqc_build/src"
Z="$ROOT/impls/hqc-archive-submissions/archive_submissions.zip"
echo "== packages"
dpkg-query -W -f='${Package} ${Version}\n' libntl-dev libntl44 libgmp-dev libgf2x3 g++-13 clang-18 2>&1 || true
echo "== C++ compilers"
for c in g++-13 g++ clang++-18 clang++; do command -v "$c" >/dev/null && echo "$c: $($c --version | head -1)" || echo "$c: absent"; done
echo "== NTL config"
grep -E '^#define NTL_(VERSION|GF2X_LIB|GMP_LIP|PCLMUL|AVX)' /usr/include/NTL/config.h /usr/include/NTL/version.h 2>/dev/null || true
echo "== zip listing (Reference_Implementation/hqc-128)"
python3 -I "$ROOT/tools/zip_list.py" "$Z" 2>/dev/null | grep -E 'hqc-submission_2023-04-30|hqc-submission_2024-02-23' | head -5
for d in 2023-04-30 2024-02-23; do
  dest="r4-$d-ref-hqc128"
  if [ ! -d "$S/$dest" ]; then
    python3 -I "$ROOT/tools/zip_extract.py" "$Z" "hqc-submission_$d.zip" Reference_Implementation/hqc-128 "$S/$dest"
  else echo "exists: $dest"; fi
  echo "== $dest"
  (cd "$S/$dest" && find . -type f | sort)
done
