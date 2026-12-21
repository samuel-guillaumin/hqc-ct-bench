#!/bin/bash
# Phase 1, step 3: print secret-key formats and sizes of each HQC target (read-only).
cd "$HOME/hqc_build/src" || exit 1
for f in r4-2023-04-30-opt-hqc128/src/parsing.c pqclean-2cc6471/crypto_kem/hqc-128/clean/parsing.c hqc-v5.0.0/src/ref/parsing.c hqc-v5.0.0/src/x86_64/common/parsing.c; do
  echo "===== $f"
  awk '/secret_key_to_string|secret_key_from_string/,/^}/' "$f"
done
echo "===== sizes"
grep -n -E 'define (SECRET_KEY_BYTES|PUBLIC_KEY_BYTES|SEED_BYTES|SEED_BYTES|VEC_K_SIZE_BYTES|CIPHERTEXT_BYTES|SHARED_SECRET_BYTES|CRYPTO_[A-Z]+)\b' \
  r4-2023-04-30-opt-hqc128/src/parameters.h r4-2023-04-30-opt-hqc128/src/api.h \
  pqclean-2cc6471/crypto_kem/hqc-128/clean/parameters.h pqclean-2cc6471/crypto_kem/hqc-128/clean/api.h \
  hqc-v5.0.0/src/ref/hqc-1/parameters.h hqc-v5.0.0/src/common/hqc-1/*.h 2>/dev/null
echo "===== v5.0.0 common/hqc-1 and kem API names"
ls hqc-v5.0.0/src/common/hqc-1; grep -n -E '^int |^void ' hqc-v5.0.0/src/common/kem.c
echo "===== R4 keygen"; awk '/void hqc_pke_keygen/,/^}/' r4-2023-04-30-opt-hqc128/src/hqc.c
