#!/bin/bash
# Phase 1, step 3: read build dependencies of each target (read-only).
cd "$HOME/hqc_build/src" || exit 1
echo "===== PQClean includes"; grep -h '#include "' pqclean-2cc6471/crypto_kem/hqc-128/clean/*.c | sort | uniq -c
echo "===== PQClean Makefile"; cat pqclean-2cc6471/crypto_kem/hqc-128/clean/Makefile
echo "===== PQClean common files"; ls pqclean-2cc6471/common
echo "===== v5.0.0 symmetric.c prng part"; awk '/prng/{p=1} p{print} /^}/{if(p) {p=0}}' hqc-v5.0.0/src/common/symmetric.c | head -60
echo "===== v5.0.0 who calls prng_get_bytes"; grep -rn 'prng_get_bytes' hqc-v5.0.0/src
echo "===== R4 who calls shake_prng"; grep -rn 'shake_prng(' r4-2023-04-30-opt-hqc128/src | grep -v '^.*://'
echo "===== kyber ref files"; ls kyber-4ecce06/ref; grep -n 'define\|crypto_kem' kyber-4ecce06/ref/api.h | head -40
echo "===== kyber randombytes users"; grep -rn 'randombytes(' kyber-4ecce06/ref/*.c
