#!/bin/bash
# Phase 1, step 1: identify the last Kyber reference commit before the KyberSlash fixes (no checkout).
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)/impls/kyber"
g() { git -C "$R" "$@"; }
P=$(g rev-parse bc8e640^)
echo "### parent of bc8e640 (first KyberSlash fix) = $P"
g log -1 --format='%cI %an | %s' "$P"
echo "### '/ KYBER_Q' style divisions in ref/ at parent"
g grep -n 'KYBER_Q' "$P" -- ref/poly.c ref/polyvec.c | grep '/' || echo none
echo "### same after both fixes (272125f)"
g grep -n 'KYBER_Q' 272125f -- ref/poly.c ref/polyvec.c | grep '/' || echo none
