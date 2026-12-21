#!/bin/bash
# Read-only inspection of the two R4 C++ reference implementations (working copies in ~/hqc_build/src).
set -uo pipefail
A="$HOME/hqc_build/src/r4-2023-04-30-ref-hqc128"
B="$HOME/hqc_build/src/r4-2024-02-23-ref-hqc128"
echo "== parameters.h (sizes)"
grep -nE 'define (SEED_BYTES|VEC_K_SIZE_BYTES|SECRET_KEY_BYTES|PUBLIC_KEY_BYTES|PARAM_N|PARAM_OMEGA|PARAM_OMEGA_R|SALT_SIZE_BYTES)\b' "$A/src/parameters.h"
echo "== hqc_pke_keygen / sk layout"
grep -nE 'sk|seed' "$A/src/parsing.cpp" | head -30
echo "== NTL / modulo / prng use"
grep -nE 'shake_prng|NTL|GF2X|%' "$A"/src/vector.cpp "$A"/src/gf2x.cpp "$A"/src/hqc.cpp | head -60
echo "== diff 2023-04-30 vs 2024-02-23"
diff -r "$A" "$B"
echo "diff exit: $?"
