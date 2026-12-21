#!/bin/bash
# Phase 1, step 1: read-only inspection of the official HQC repository (no checkout).
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)/impls/hqc-official"
g() { git -C "$R" "$@"; }
echo "### remote"; g remote -v
echo "### branches"; g branch -r -v --no-abbrev
echo "### tags (name -> commit, date)"
g for-each-ref refs/tags --format='%(refname:short) %(*objectname)%(objectname) %(creatordate:iso-strict)'
echo "### full log (all refs)"; g log --all --format='%H %cI %an | %s' --date-order
echo "### cited hashes"
for h in f46e5422 161cd4fd 296425bd 06567cc; do
  printf '%s: ' "$h"
  if full=$(g rev-parse --verify -q "$h^{commit}"); then
    echo "FOUND $full $(g log -1 --format='%cI | %s' "$full")"
    echo "   tags: $(g tag --points-at "$full" | tr '\n' ' ')"
    echo "   in branches: $(g branch -r --contains "$full" | tr -d ' ' | tr '\n' ' ')"
  else echo "NOT FOUND"; fi
done
echo "### top-level tree at HEAD"; g ls-tree --name-only origin/HEAD
echo "### CHANGELOG candidates"; g ls-tree -r --name-only origin/HEAD | grep -iE 'change|news|history|readme' || true
