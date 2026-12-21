#!/bin/bash
# Phase 1, step 2: download Valgrind 3.22.0 (+ signature) and the KyberSlash variable-latency patch 20240730.
# Downloads go to ~/hqc_build/downloads (Linux filesystem). Records size and SHA-256 in results/phase1/tooling/.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase1/tooling"
D="$HOME/hqc_build/downloads"
mkdir -p "$D" "$OUT"
cd "$D"
URLS=(
  https://sourceware.org/pub/valgrind/valgrind-3.22.0.tar.bz2
  https://sourceware.org/pub/valgrind/valgrind-3.22.0.tar.bz2.asc
  https://kyberslash.cr.yp.to/valgrind-varlat-patch-20240730.tar.gz
)
{
  echo "downloaded (UTC): $(date -u +%FT%TZ)"
  for u in "${URLS[@]}"; do
    f="${u##*/}"
    [ -f "$f" ] || curl -fsSL --retry 3 -o "$f" "$u"
    echo "$u"
    echo "  size: $(stat -c %s "$f")  sha256: $(sha256sum "$f" | cut -d' ' -f1)"
  done
} | tee "$OUT/downloads.txt"
