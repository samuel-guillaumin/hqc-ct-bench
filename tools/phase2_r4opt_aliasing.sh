#!/bin/bash
# Phase 2: does strict aliasing also explain the shared_secrets_match=0 of the R4 optimized implementation
# (open question of Phase 1)? Native runs, gcc-13, with and without -fno-strict-aliasing. Usage: phase2_r4opt_aliasing.sh N
set -uo pipefail
N="${1:-20}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VP="$HOME/opt/valgrind-3.22.0-varlat"
W="$HOME/hqc_build/r4alias"; mkdir -p "$W"
for T in 2023-04-30 2024-02-23; do
  D="$HOME/hqc_build/src/r4-$T-opt-hqc128"
  SRCS="$(ls "$D"/src/*.c | grep -v -E 'main_(hqc|kat)\.c') $D/lib/fips202/fips202.c"
  for O in O2 Os O3; do
    for X in "" "-fno-strict-aliasing"; do
      b="$W/r4opt-$T-$O${X:+-nsa}"
      gcc-13 -$O -g -std=c99 -mavx -mavx2 -mbmi -mpclmul $X -I$VP/include -DTARGET_HQC_R4_OPT128 -I$D/src -I$D/lib/fips202 \
        -o "$b" "$ROOT/tools/harness/ct_kem_harness.c" $SRCS -Wl,--wrap=shake_prng 2>/dev/null || { echo "$b BUILD ERROR"; continue; }
      ok=0; for i in $(seq 1 "$N"); do "$b" none 2>/dev/null | grep -q 'match=1' && ok=$((ok+1)); done
      printf '%-40s %2d/%d match\n' "$(basename "$b")" "$ok" "$N"
    done
  done
  gcc-13 -O2 -std=c99 -mavx -mavx2 -mbmi -mpclmul -Wstrict-aliasing=1 -I$D/src -I$D/lib/fips202 -c "$D/src/reed_muller.c" -o /dev/null 2>&1 | grep -E 'warning' | head -5
done
