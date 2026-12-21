#!/bin/bash
# Phase 2: build one TARGET with one compiler CC and one option set OPTSET, run the ctgrind/TIMECOP harness
# (tools/harness/ct_kem_harness.c) in the 4 modes under the PATCHED Valgrind, archive raw outputs.
# Derived from tools/phase1_ct_run.sh (left untouched). For the O-level option sets of the Phase 1 targets,
# the compile command is the same as in Phase 1 (so the Phase 1 table must be reproduced).
#
# Usage: phase2_ct_run.sh TARGET CC OPTSET [OUTROOT]
#   TARGET : pqclean-hqc128 | r4opt-2023-04-30 | r4opt-2024-02-23 | r4ref-2023-04-30 | hqcv5.0.0-ref-hqc1
#            | kyber512-4ecce06 | kyber512-272125f
#            | hqcv5.1-ref-hqc{1,3,5} | hqcv5.1-avx-hqc{1,3,5}
#   CC     : gcc-13 | gcc-14 | gcc-15 | gcc-16 | clang-18 | clang-20
#   OPTSET : O0 O1 O2 O3 Os (all targets) | spec (v5.1) | cmake (v5.1 avx) | Oz (clang, avx targets)
#   OUTROOT: default results/phase2/bench
# Env: HARNESS_EXTRA_DEFS (e.g. -DHARNESS_NO_DECLASSIFY), RUN_TAG (suffix of the output dir, e.g. -rerun2)
# Exit codes: 0 ok, 2 usage, 3 build failed, 4 combination not applicable (nothing written but a SKIP file).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$1"; CC="$2"; OPTSET="$3"; OUTROOT="${4:-$ROOT/results/phase2/bench}"
S="$HOME/hqc_build/src"
VP="$HOME/opt/valgrind-3.22.0-varlat"
TAG="$CC-$OPTSET${RUN_TAG:-}"
B="$HOME/hqc_build/bin2/$TARGET/$TAG"
OUT="$OUTROOT/$TARGET/$TAG"
H="$ROOT/tools/harness/ct_kem_harness.c"

# ---- compiler drivers
case "$CC" in
  gcc-13|gcc-14|clang-18|clang-20) CCBIN="$CC" ;;
  gcc-15) CCBIN="$HOME/opt/gcc-15.2.0/bin/gcc-15" ;;
  gcc-16) CCBIN="$HOME/opt/gcc-16.2.0/bin/gcc-16" ;;
  *) echo "unknown CC $CC"; exit 2 ;;
esac
case "$CC" in clang-*) FAMILY=clang ;; *) FAMILY=gcc ;; esac

skip() { mkdir -p "$OUT"; echo "SKIP: $1" > "$OUT/SKIP.txt"; echo "SKIP $TARGET $CC $OPTSET: $1"; exit 4; }

# ---- option sets
AVXF="-mavx -mavx2 -mbmi -mpclmul"   # Phase 1 R4-opt flags, = CMake x86_64 machine flags
is_avx=no
case "$TARGET" in r4opt-*|hqcv5.1-avx-*|hqcfix*-avx-*) is_avx=yes ;; esac
case "$OPTSET" in
  O0|O1|O2|O3|Os) OPTF="-$OPTSET"; MACH=""; [ $is_avx = yes ] && MACH="$AVXF" ;;
  Oz)   [ $FAMILY = clang ] && [ $is_avx = yes ] || skip "Oz only for clang on AVX targets"
        OPTF="-Oz"; MACH="$AVXF" ;;
  spec) case "$TARGET" in hqcv5.1-ref-*) OPTF="-O3 -funroll-all-loops"; MACH="" ;;
                          hqcv5.1-avx-*|hqcfix*-avx-*) OPTF="-O3 -funroll-all-loops"; MACH="-mavx -mavx2 -mpclmul" ;;
                          *) skip "spec only for v5.1 targets" ;; esac ;;
  cmake) case "$TARGET" in hqcv5.1-avx-*|hqcfix*-avx-*) MACH="$AVXF"
                             if [ $FAMILY = clang ]; then OPTF="-O3 -funroll-loops"; else OPTF="-O3 -funroll-all-loops"; fi ;;
                           *) skip "cmake set only for v5.1 avx (ref cmake = O3)" ;; esac ;;
  *) echo "unknown OPTSET $OPTSET"; exit 2 ;;
esac
COMMON="$OPTF -g -std=c99 -I$VP/include"
EXTRA="$MACH"; LDEXTRA=""; CXX=""

case "$TARGET" in
  pqclean-hqc128)
    D="$S/pqclean-2cc6471"; SRCDIR="$D/crypto_kem/hqc-128/clean"
    SRCS="$(ls "$SRCDIR"/*.c) $D/common/fips202.c"
    INC="-I$SRCDIR -I$D/common"; DEF="-DTARGET_PQCLEAN_HQC128" ;;
  r4opt-2023-04-30|r4opt-2024-02-23)
    D="$S/r4-${TARGET#r4opt-}-opt-hqc128"; SRCDIR="$D/src"
    SRCS="$(ls "$SRCDIR"/*.c | grep -v -E 'main_(hqc|kat)\.c') $D/lib/fips202/fips202.c"
    INC="-I$SRCDIR -I$D/lib/fips202"; DEF="-DTARGET_HQC_R4_OPT128"
    LDEXTRA="-Wl,--wrap=shake_prng" ;;
  r4ref-2023-04-30)
    D="$S/r4-2023-04-30-ref-hqc128"; SRCDIR="$D/src"
    SRCS="$(ls "$SRCDIR"/*.cpp | grep -v -E 'main_hqc\.cpp') $D/lib/fips202/fips202.c"
    INC="-I$SRCDIR -I$D/lib/fips202"; DEF="-DTARGET_HQC_R4_REF128"
    GCC13DIR=/usr/lib/gcc/x86_64-linux-gnu/13
    case "$CC" in
      gcc-13) CXX=g++-13 ;;
      gcc-14) skip "g++-14 / libstdc++-14-dev not installed (no C++ driver for gcc-14)" ;;
      gcc-15) CXX="$HOME/opt/gcc-15.2.0/bin/g++-15"; LDEXTRA="-Wl,-rpath,$HOME/opt/gcc-15.2.0/lib64" ;;
      gcc-16) CXX="$HOME/opt/gcc-16.2.0/bin/g++-16"; LDEXTRA="-Wl,-rpath,$HOME/opt/gcc-16.2.0/lib64" ;;
      clang-18|clang-20) CXX="clang++-${CC#clang-} --gcc-install-dir=$GCC13DIR" ;;
    esac
    COMMON="$OPTF -g -std=c++17 -I$VP/include"
    LDEXTRA="-x none -Wl,--wrap=_Z10shake_prngPhj -lntl -lgmp -pthread $LDEXTRA" ;;
  hqcv5.0.0-ref-hqc1)
    D="$S/hqc-v5.0.0"; SRCDIR="$D/src"
    SRCS="$(ls "$D"/src/common/*.c "$D"/src/ref/*.c) $(ls "$D"/src/ref/hqc-1/*.c 2>/dev/null || true) $D/lib/fips202/fips202.c"
    INC="-I$D/src/common -I$D/src/common/hqc-1 -I$D/src/ref -I$D/src/ref/hqc-1 -I$D/lib/fips202"
    DEF="-DTARGET_HQC_V5_REF1 -DHQC_ARCH_REF=1"; LDEXTRA="-Wl,--wrap=prng_get_bytes" ;;
  kyber512-4ecce06|kyber512-272125f)
    D="$S/kyber-${TARGET#kyber512-}/ref"; SRCDIR="$D"
    SRCS="$(for f in kem indcpa polyvec poly ntt cbd reduce verify fips202 symmetric-shake; do echo "$D/$f.c"; done)"
    INC="-I$D"; DEF="-DTARGET_KYBER512_REF -DKYBER_K=2" ;;
  hqcv5.1-ref-hqc[135])
    V="hqc-${TARGET##*-hqc}"; D="$S/hqc-v5.1.0"
    SRCS="$(ls "$D"/src/common/*.c "$D"/src/ref/*.c) $(ls "$D"/src/ref/$V/*.c 2>/dev/null || true) $D/lib/fips202/fips202.c"
    INC="-I$D/src/common -I$D/src/common/$V -I$D/src/ref -I$D/src/ref/$V -I$D/lib/fips202"
    DEF="-DTARGET_HQC_V51"; LDEXTRA="-Wl,--wrap=hash_i -Wl,--wrap=hqc_pke_keygen" ;;
  hqcv5.1-avx-hqc[135]|hqcfix85777a69-avx-hqc[135])
    V="hqc-${TARGET##*-hqc}"; D="$S/hqc-v5.1.0"
    case "$TARGET" in hqcfix*) D="$S/hqc-fix-85777a69" ;; esac
    SRCS="$(ls "$D"/src/common/*.c "$D"/src/x86_64/common/*.c "$D"/src/x86_64/common/$V/*.c "$D"/src/x86_64/avx256/*.c "$D"/src/x86_64/avx256/$V/*.c) $D/lib/fips202/fips202.c"
    INC="-I$D/src/common -I$D/src/common/$V -I$D/src/x86_64/common -I$D/src/x86_64/common/$V -I$D/src/x86_64/avx256 -I$D/src/x86_64/avx256/$V -I$D/lib/fips202"
    DEF="-DTARGET_HQC_V51"; LDEXTRA="-Wl,--wrap=hash_i -Wl,--wrap=hqc_pke_keygen" ;;
  *) echo "unknown target $TARGET"; exit 2 ;;
esac
DEF="$DEF ${HARNESS_EXTRA_DEFS:-}"
mkdir -p "$B" "$OUT"
if [ -n "$CXX" ]; then
  CMD="$CXX $COMMON $EXTRA $DEF $INC -o $B/harness -x c++ $H $SRCS $LDEXTRA"
  VERCMD="${CXX%% *}"
else
  CMD="$CCBIN $COMMON $EXTRA $DEF $INC -o $B/harness $H $SRCS $LDEXTRA"
  VERCMD="$CCBIN"
fi
{
  echo "date (UTC): $(date -u +%FT%TZ)"
  echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-)"
  echo "compiler: $($VERCMD --version | head -1)"
  echo "valgrind: $VP/bin/valgrind ($("$VP/bin/valgrind" --version)) + KyberSlash varlat patch 20240730"
  echo "target: $TARGET  optset: $OPTSET  extra defs: ${HARNESS_EXTRA_DEFS:-none}"
  echo "build: $CMD"
} > "$OUT/build.txt"
T0=$(date +%s)
if ! $CMD >> "$OUT/build.txt" 2>&1; then echo "BUILD FAILED" >> "$OUT/build.txt"; echo "BUILD FAILED $TARGET $CC $OPTSET"; exit 3; fi
T1=$(date +%s)
sha256sum "$B/harness" >> "$OUT/build.txt"
for PH in none keygen encaps decaps; do
  "$VP/bin/valgrind" --tool=memcheck --track-origins=yes --num-callers=40 --error-limit=no \
    --xml=yes --xml-file="$OUT/$PH.xml" --log-file="$OUT/$PH.log" "$B/harness" "$PH" > "$OUT/$PH.stdout" 2>&1 || true
  python3 -I "$ROOT/tools/vg_summarize.py" "$OUT/$PH.xml" "$S" > "$OUT/$PH.tsv"
  python3 -I "$ROOT/tools/vg_summarize.py" "$OUT/$PH.xml" "$S" --agg > "$OUT/$PH.agg.tsv"
  printf '%-20s %-9s %-6s %-7s branch=%-3s memidx=%-3s varlat=%-3s other=%-3s  %s\n' "$TARGET" "$CC" "$OPTSET" "$PH" \
    "$(grep -c '^branch' "$OUT/$PH.tsv" || true)" "$(grep -c '^memidx' "$OUT/$PH.tsv" || true)" \
    "$(grep -c '^varlat' "$OUT/$PH.tsv" || true)" "$(grep -c '^other' "$OUT/$PH.tsv" || true)" "$(tr '\n' ' ' < "$OUT/$PH.stdout")"
done
echo "seconds: build=$((T1 - T0)) valgrind=$(( $(date +%s) - T1 ))" >> "$OUT/build.txt"
