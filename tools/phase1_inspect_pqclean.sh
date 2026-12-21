#!/bin/bash
# Phase 1, step 1: read-only inspection of PQClean (no checkout).
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)/impls/PQClean"
g() { git -C "$R" "$@"; }
echo "### origin/HEAD"; g log -1 --format='%H %cI %s' origin/HEAD
echo "### 2cc6471"
if full=$(g rev-parse --verify -q "2cc6471^{commit}"); then
  echo "FOUND $full"; g log -1 --format=fuller "$full"
  echo "in branches: $(g branch -r --contains "$full" | tr -d ' ' | tr '\n' ' ')"
  echo "### hqc dirs at 2cc6471"; g ls-tree --name-only "$full" crypto_kem/ | grep -i hqc
  echo "### hqc-128 files at 2cc6471"; g ls-tree -r --name-only "$full" crypto_kem/hqc-128
else echo "NOT FOUND"; fi
echo "### history touching crypto_kem/hqc-* (all commits, oldest last)"
g log --format='%H %cI %an | %s' origin/HEAD -- 'crypto_kem/hqc-128' 'crypto_kem/hqc-192' 'crypto_kem/hqc-256'
echo "### hqc dirs at origin/HEAD"; g ls-tree --name-only origin/HEAD crypto_kem/ | grep -i hqc || echo "(none)"
