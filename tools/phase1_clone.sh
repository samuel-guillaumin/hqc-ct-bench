#!/bin/bash
# Phase 1, step 1: read-only clones of third-party repositories into impls/.
# Clones are never modified in place. Run from WSL2.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT/impls"
git config --global --get core.autocrlf || true
clone() { # url dir
  if [ -d "$2/.git" ]; then echo "exists: $2"; else git clone --no-checkout "$1" "$2"; fi
}
clone https://gitlab.com/pqc-hqc/hqc.git hqc-official
clone https://github.com/PQClean/PQClean.git PQClean
clone https://github.com/pq-crystals/kyber.git kyber
for d in hqc-official PQClean kyber; do
  echo "== $d"; git -C "$d" log -1 --format='%H %cI %s' origin/HEAD 2>/dev/null || git -C "$d" log -1 --format='%H %cI %s' --all
done
