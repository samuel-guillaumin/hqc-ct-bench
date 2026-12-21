#!/bin/bash
# Phase 1, step 3: read v5.0.0 KEM keypair/decaps and dk layout (read-only).
cd "$HOME/hqc_build/src/hqc-v5.0.0" || exit 1
sed -n '1,240p' src/common/kem.c
echo "===== dk/ek parsing helpers"
grep -rn -E 'dk_pke|dk_kem|ek_pke|SEED_BYTES|SALT_BYTES|define (PARAM_SECURITY_BYTES|SEED_BYTES|SALT_BYTES)' src/ref/hqc-1/parameters.h src/common/hqc-1/api.h | head -30
echo "===== CMake src"; cat src/CMakeLists.txt
echo "===== randombytes users"; grep -rn 'prng_get_bytes\|prng_init\|randombytes' src | head
