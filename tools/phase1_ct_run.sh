#!/bin/bash
# Phase 1, step 3: build one target with one compiler and one -O level, run the ctgrind/TIMECOP harness
# for the three phases under the PATCHED Valgrind, and archive raw outputs.
#
# Usage: phase1_ct_run.sh TARGET CC OPT
#   TARGET: pqclean-hqc128 | r4opt-2023-04-30 | r4ref-2023-04-30 | r4opt-2024-02-23 | hqcv5.0.0-ref-hqc1 | kyber512-4ecce06 | kyber512-272125f
#   CC    : gcc-13 | clang-18 | gcc-14
#   OPT   : O0 | O1 | O2 | O3 | Os
# Results: results/phase1/repro/TARGET/CC-OPT/{build.txt, PHASE.xml, PHASE.log, PHASE.tsv, PHASE.stdout}
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$1"; CC="$2"; OPT="$3"
S="$HOME/hqc_build/src"
VP="$HOME/opt/valgrind-3.22.0-varlat"
B="$HOME/hqc_build/bin/$TARGET/$CC-$OPT"
OUT="$ROOT/results/phase1/repro/$TARGET/$CC-$OPT"
mkdir -p "$B" "$OUT"
H="$ROOT/tools/harness/ct_kem_harness.c"
COMMON="-$OPT -g -std=c99 -I$VP/include"
EXTRA=""; LDEXTRA=""
case "$TARGET" in
  pqclean-hqc128)
    D="$S/pqclean-2cc6471"; SRCDIR="$D/crypto_kem/hqc-128/clean"
    SRCS="$(ls "$SRCDIR"/*.c) $D/common/fips202.c"
    INC="-I$SRCDIR -I$D/common"; DEF="-DTARGET_PQCLEAN_HQC128" ;;
  r4opt-2023-04-30|r4opt-2024-02-23)
    D="$S/r4-${TARGET#r4opt-}-opt-hqc128"; SRCDIR="$D/src"
    SRCS="$(ls "$SRCDIR"/*.c | grep -v -E 'main_(hqc|kat)\.c') $D/lib/fips202/fips202.c"
    INC="-I$SRCDIR -I$D/lib/fips202"; DEF="-DTARGET_HQC_R4_OPT128"
    EXTRA="-mavx -mavx2 -mbmi -mpclmul"; LDEXTRA="-Wl,--wrap=shake_prng" ;;
  r4ref-2023-04-30)
    # R4 reference implementation, C++ with NTL (identical to the 2024-02-23 package: see r4ref_inspect.txt).
    # Everything is compiled as C++ (as the upstream Makefile does with g++), with the C++ driver of CC.
    # NTL/gf2x/GMP are the precompiled Ubuntu packages: the -O level does NOT apply to them.
    D="$S/r4-2023-04-30-ref-hqc128"; SRCDIR="$D/src"
    SRCS="$(ls "$SRCDIR"/*.cpp | grep -v -E 'main_hqc\.cpp') $D/lib/fips202/fips202.c"
    INC="-I$SRCDIR -I$D/lib/fips202"; DEF="-DTARGET_HQC_R4_REF128"
    # clang++-18 picks the newest GCC install (gcc-14, whose libstdc++-14-dev headers are not installed):
    # pin it to GCC 13's libstdc++, the Ubuntu 24.04 default and the same one g++-13 uses.
    case "$CC" in gcc-13) CXX=g++-13 ;; clang-18) CXX="clang++-18 --gcc-install-dir=/usr/lib/gcc/x86_64-linux-gnu/13" ;; *) echo "no C++ driver for $CC"; exit 2 ;; esac
    COMMON="-$OPT -g -std=c++17 -I$VP/include"
    # Upstream Makefile also passes -lgf2x; only the runtime package libgf2x3 is installed (no .so link),
    # and libntl.so already depends on libgf2x.so.3 (DT_NEEDED), so it is omitted here.
    LDEXTRA="-x none -Wl,--wrap=_Z10shake_prngPhj -lntl -lgmp -pthread" ;;
  hqcv5.0.0-ref-hqc1)
    D="$S/hqc-v5.0.0"; SRCDIR="$D/src"
    SRCS="$(ls "$D"/src/common/*.c "$D"/src/ref/*.c) $(ls "$D"/src/ref/hqc-1/*.c 2>/dev/null || true) $D/lib/fips202/fips202.c"
    INC="-I$D/src/common -I$D/src/common/hqc-1 -I$D/src/ref -I$D/src/ref/hqc-1 -I$D/lib/fips202"
    DEF="-DTARGET_HQC_V5_REF1 -DHQC_ARCH_REF=1"; LDEXTRA="-Wl,--wrap=prng_get_bytes" ;;
  kyber512-4ecce06|kyber512-272125f)
    D="$S/kyber-${TARGET#kyber512-}/ref"; SRCDIR="$D"
    SRCS="$(for f in kem indcpa polyvec poly ntt cbd reduce verify fips202 symmetric-shake; do echo "$D/$f.c"; done)"
    INC="-I$D"; DEF="-DTARGET_KYBER512_REF -DKYBER_K=2" ;;
  *) echo "unknown target $TARGET"; exit 2 ;;
esac
if [ -n "${CXX:-}" ]; then
  CMD="$CXX $COMMON $EXTRA $DEF $INC -o $B/harness -x c++ $H $SRCS $LDEXTRA"
else
  CMD="$CC $COMMON $EXTRA $DEF $INC -o $B/harness $H $SRCS $LDEXTRA"
fi
{
  echo "date (UTC): $(date -u +%FT%TZ)"
  echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-)"
  echo "compiler: $(${CXX:-$CC} --version | head -1)"
  echo "valgrind: $VP/bin/valgrind ($("$VP/bin/valgrind" --version)) + KyberSlash varlat patch 20240730"
  echo "build: $CMD"
} > "$OUT/build.txt"
$CMD >> "$OUT/build.txt" 2>&1
sha256sum "$B/harness" >> "$OUT/build.txt"
for PH in none keygen encaps decaps; do
  "$VP/bin/valgrind" --tool=memcheck --track-origins=yes --num-callers=40 --error-limit=no \
    --xml=yes --xml-file="$OUT/$PH.xml" --log-file="$OUT/$PH.log" "$B/harness" "$PH" > "$OUT/$PH.stdout" 2>&1 || true
  python3 -I "$ROOT/tools/vg_summarize.py" "$OUT/$PH.xml" "$S" > "$OUT/$PH.tsv"
  python3 -I "$ROOT/tools/vg_summarize.py" "$OUT/$PH.xml" "$S" --agg > "$OUT/$PH.agg.tsv"
  printf '%-20s %-9s %-3s %-7s branch=%-3s memidx=%-3s varlat=%-3s other=%-3s  %s\n' "$TARGET" "$CC" "$OPT" "$PH" \
    "$(grep -c '^branch' "$OUT/$PH.tsv")" "$(grep -c '^memidx' "$OUT/$PH.tsv")" \
    "$(grep -c '^varlat' "$OUT/$PH.tsv")" "$(grep -c '^other' "$OUT/$PH.tsv")" "$(cat "$OUT/$PH.stdout" | tr '\n' ' ')"
done
