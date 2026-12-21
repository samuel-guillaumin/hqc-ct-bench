#!/bin/bash
# Phase 2: isolate the functional failure (shared_secrets_match=0) of v5.1 avx256 with GCC -O2/-Os.
# Builds the harness natively (no Valgrind run) for variants and counts matches over N runs.
# Usage: phase2_match_isolate.sh N
set -uo pipefail
N="${1:-20}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
VP="$HOME/opt/valgrind-3.22.0-varlat"
W="$HOME/hqc_build/match_isolate"; mkdir -p "$W"
build_run() { # label CC TREE FLAGS
  local lab="$1" C="$2" D="$3" F="$4" V=hqc-1
  local SRCS="$(ls "$D"/src/common/*.c "$D"/src/x86_64/common/*.c "$D"/src/x86_64/common/$V/*.c "$D"/src/x86_64/avx256/*.c "$D"/src/x86_64/avx256/$V/*.c) $D/lib/fips202/fips202.c"
  local INC="-I$D/src/common -I$D/src/common/$V -I$D/src/x86_64/common -I$D/src/x86_64/common/$V -I$D/src/x86_64/avx256 -I$D/src/x86_64/avx256/$V -I$D/lib/fips202"
  if ! $C -std=c99 -g $F -I$VP/include -DTARGET_HQC_V51 $INC -o "$W/$lab" "$ROOT/tools/harness/ct_kem_harness.c" $SRCS -Wl,--wrap=hash_i -Wl,--wrap=hqc_pke_keygen 2>"$W/$lab.err"; then
    echo "$lab: BUILD ERROR"; return; fi
  local ok=0; for i in $(seq 1 "$N"); do "$W/$lab" none 2>/dev/null | grep -q 'match=1' && ok=$((ok+1)); done
  printf '%-48s %2d/%d match   (%s)\n' "$lab" "$ok" "$N" "$F"
}
S51="$HOME/hqc_build/src/hqc-v5.1.0"; SFIX="$HOME/hqc_build/src/hqc-fix-85777a69"
G15="$HOME/opt/gcc-15.2.0/bin/gcc-15"
A="-mavx -mavx2 -mbmi -mpclmul"
for CCN in gcc-13 gcc-15; do
  C=$CCN; [ $CCN = gcc-15 ] && C="$G15"
  for O in O2 Os O3; do
    build_run "$CCN-$O-v5.1"                         "$C" "$S51"  "-$O $A"
    build_run "$CCN-$O-v5.1-fno-strict-aliasing"     "$C" "$S51"  "-$O $A -fno-strict-aliasing"
    build_run "$CCN-$O-fix85777a69"                  "$C" "$SFIX" "-$O $A"
  done
  build_run "$CCN-O2-v5.1-Wstrict-aliasing=1" "$C" "$S51" "-O2 $A -Wstrict-aliasing=1"
done
echo "--- warnings of the -Wstrict-aliasing=1 builds:"
cat "$W"/*Wstrict-aliasing*.err | grep -E 'warning' | sort -u | head -20
