#!/bin/bash
# Phase 1, step 2: read the KyberSlash patch section and HEAD the candidate files (no download of the files themselves).
set -uo pipefail
B=https://kyberslash.cr.yp.to
echo "### $B/papers.html lines 75-100"
curl -fsSL "$B/papers.html" | sed -n '75,100p'
for f in valgrind-varlat-patch-20240730.tar.gz valgrind-varlat-patch-20240808.txt valgrind-try-patch-20250805.txt valgrind-varlat-patch-20250805.txt; do
  echo; echo "== $B/$f"; curl -sIL "$B/$f" | grep -i -E '^HTTP|content-length|last-modified'
done
for u in https://sourceware.org/pub/valgrind/valgrind-3.22.0.tar.bz2 https://sourceware.org/pub/valgrind/valgrind-3.22.0.tar.bz2.asc; do
  echo; echo "== $u"; curl -sIL "$u" | grep -i -E '^HTTP|content-length|last-modified'
done
