#!/bin/bash
# Phase 3, step 1: check that the API used by TARGET_HQC_V51 (tools/harness/ct_kem_harness.c) did not change
# between HQC v5.1.0 and v5.1.1. Read-only on the sources. Usage: phase3_api_diff.sh > results/phase3/api_diff_v510_v511.txt
set -uo pipefail
S="$HOME/hqc_build/src"; A="$S/hqc-v5.1.0"; B="$S/hqc-v5.1.1"
echo "date (UTC): $(date -u +%FT%TZ)"
echo "A = $A ; B = $B (0b97cb0c70eed06fe1763eeb9b9ef301574b9e8f)"
echo
echo "### 1. Public KEM signatures (hqc_kem_keygen/encaps/decaps)"
for V in "$A" "$B"; do echo "--- $V"; grep -n -E '^(int8_t|int) hqc_kem_(keygen|encaps|decaps)\(' "$V/src/common/hqc-kem.c"; done
echo
echo "### 2. hash_i (symmetric.h / symmetric.c)"
for V in "$A" "$B"; do echo "--- $V"; grep -n 'hash_i' "$V/src/common/symmetric.h" "$V/src/common/symmetric.c"; done
echo
echo "### 3. hqc_pke_keygen (x86_64/common/hqc.h, ref/hqc.h)"
for V in "$A" "$B"; do echo "--- $V"; grep -n 'hqc_pke_keygen' "$V/src/x86_64/common/hqc.h" "$V/src/ref/hqc.h"; done
echo
echo "### 4. randombytes calls in hqc-kem.c (order matters for the harness: encaps = m, then salt)"
for V in "$A" "$B"; do echo "--- $V"; grep -n -E 'randombytes\(|^(static )?int8_t hqc_kem_' "$V/src/common/hqc-kem.c"; done
echo
echo "### 5. CRYPTO_* constants and the sizes they use, hqc-1/3/5 (hqc-kem.h, parameters.h)"
for P in hqc-1 hqc-3 hqc-5; do
  for V in "$A" "$B"; do
    echo "--- $V $P"
    grep -h -n -E '#define (CRYPTO_[A-Z_]+|SEED_BYTES|SALT_BYTES|PUBLIC_KEY_BYTES_[A-Z]+|SECRET_KEY_BYTES_[A-Z]+|CIPHERTEXT_BYTES_[A-Z]+|SHARED_SECRET_BYTES_[A-Z]+|PARAM_K) ' \
      $(ls "$V"/src/common/$P/*.h "$V"/src/x86_64/common/$P/parameters.h 2>/dev/null) | sed 's/ *\/\/\/.*//; s/ *\/\*.*//'
  done
done
echo
echo "### 6. Full diff of hqc-kem.c (for the record)"
diff -u "$A/src/common/hqc-kem.c" "$B/src/common/hqc-kem.c"
echo
echo "### 7. Files of the avx256 build set present only in one version"
for d in src/common src/x86_64/common src/x86_64/avx256; do diff -q "$A/$d" "$B/$d" | grep '^Only' ; done
true
