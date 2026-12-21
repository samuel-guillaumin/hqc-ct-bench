#!/bin/bash
# Phase 1, step 3: find in Lai et al. (2025/2162) which HQC implementations/builds were tested with CT-grind.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
T="$HOME/hqc_build/text"; mkdir -p "$T"
pdftotext -layout "$ROOT/docs/sources/2025-2162.pdf" "$T/2025-2162.txt"
grep -n -i -E 'reference implementation|optimi[sz]ed implementation|avx|NTL|ct-grind|ctgrind|three|round 4|round-4|R4|github|-O[0-3s]|gcc|clang' "$T/2025-2162.txt" | head -120
