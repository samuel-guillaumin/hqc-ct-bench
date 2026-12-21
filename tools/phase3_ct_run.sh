#!/bin/bash
# Phase 3: build one TARGET with one compiler CC and one option set OPTSET, run the ctgrind/TIMECOP harness
# (tools/harness/ct_kem_harness.c, block TARGET_HQC_V51) in the 4 modes under the PATCHED Valgrind, archive raw outputs.
# Derived from tools/phase2_ct_run.sh (left untouched): same compile commands and option sets for the v5.1 avx targets,
# HQC v5.1.1 targets added, more environment metadata archived (lscpu, uname -a, full compiler --version).
#
# Usage: phase3_ct_run.sh TARGET CC OPTSET [OUTROOT]
#   TARGET : hqcv5.1-avx-hqc{1,3,5}        HQC v5.1.0 (06567ccb), positive witness for finding B
#            hqcv5.1.1-avx-hqc{1,3,5}      HQC v5.1.1 (0b97cb0c), upstream, unmodified
#            hqcv511lane-avx-hqc{1,3,5}    working copy of v5.1.1 with CT_OPAQUE on the lane mask
#                                          (~/hqc_build/work/hqc-v5.1.1-lane-opaque, results/phase3/lane_ct_opaque.patch)
#   CC     : gcc-13 | gcc-14 | gcc-15 | gcc-16 | clang-18 | clang-20
#   OPTSET : O0 O1 O2 O3 Os | Oz (clang only) | spec | cmake
#   OUTROOT: default results/phase3/bench
# Env: HARNESS_EXTRA_DEFS, RUN_TAG (as in phase 2)
# Exit codes: 0 ok, 2 usage, 3 build failed, 4 combination not applicable.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TARGET="$1"; CC="$2"; OPTSET="$3"; OUTROOT="${4:-$ROOT/results/phase3/bench}"
S="$HOME/hqc_build/src"
WK="$HOME/hqc_build/work"
VP="$HOME/opt/valgrind-3.22.0-varlat"
TAG="$CC-$OPTSET${RUN_TAG:-}"
B="$HOME/hqc_build/bin3/$TARGET/$TAG"
OUT="$OUTROOT/$TARGET/$TAG"
H="$ROOT/tools/harness/ct_kem_harness.c"

case "$CC" in
  gcc-13|gcc-14|clang-18|clang-20) CCBIN="$CC" ;;
  gcc-15) CCBIN="$HOME/opt/gcc-15.2.0/bin/gcc-15" ;;
  gcc-16) CCBIN="$HOME/opt/gcc-16.2.0/bin/gcc-16" ;;
  *) echo "unknown CC $CC"; exit 2 ;;
esac
case "$CC" in clang-*) FAMILY=clang ;; *) FAMILY=gcc ;; esac

skip() { mkdir -p "$OUT"; echo "SKIP: $1" > "$OUT/SKIP.txt"; echo "SKIP $TARGET $CC $OPTSET: $1"; exit 4; }

AVXF="-mavx -mavx2 -mbmi -mpclmul"   # = CMake x86_64 machine flags (as in phase 2)
case "$OPTSET" in
  O0|O1|O2|O3|Os) OPTF="-$OPTSET"; MACH="$AVXF" ;;
  Oz)    [ $FAMILY = clang ] || skip "Oz only for clang"; OPTF="-Oz"; MACH="$AVXF" ;;
  spec)  OPTF="-O3 -funroll-all-loops"; MACH="-mavx -mavx2 -mpclmul" ;;   # spec v5.1 sec. 5.2
  cmake) MACH="$AVXF"; if [ $FAMILY = clang ]; then OPTF="-O3 -funroll-loops"; else OPTF="-O3 -funroll-all-loops"; fi ;;
  *) echo "unknown OPTSET $OPTSET"; exit 2 ;;
esac
COMMON="$OPTF -g -std=c99 -I$VP/include"

case "$TARGET" in
  hqcv5.1-avx-hqc[135])      D="$S/hqc-v5.1.0" ;;
  hqcv5.1.1-avx-hqc[135])    D="$S/hqc-v5.1.1" ;;
  hqcv511lane-avx-hqc[135])  D="$WK/hqc-v5.1.1-lane-opaque"; [ -d "$D" ] || { echo "missing working copy $D"; exit 2; } ;;
  *) echo "unknown target $TARGET"; exit 2 ;;
esac
V="hqc-${TARGET##*-hqc}"
# same file split as hqcv5.1-avx-* in phase 2; ct_opaque.h lives in src/common (already in the include path)
SRCS="$(ls "$D"/src/common/*.c "$D"/src/x86_64/common/*.c "$D"/src/x86_64/common/$V/*.c "$D"/src/x86_64/avx256/*.c "$D"/src/x86_64/avx256/$V/*.c) $D/lib/fips202/fips202.c"
INC="-I$D/src/common -I$D/src/common/$V -I$D/src/x86_64/common -I$D/src/x86_64/common/$V -I$D/src/x86_64/avx256 -I$D/src/x86_64/avx256/$V -I$D/lib/fips202"
DEF="-DTARGET_HQC_V51 ${HARNESS_EXTRA_DEFS:-}"; LDEXTRA="-Wl,--wrap=hash_i -Wl,--wrap=hqc_pke_keygen"

mkdir -p "$B" "$OUT"
CMD="$CCBIN $COMMON $MACH $DEF $INC -o $B/harness $H $SRCS $LDEXTRA"
{
  echo "date (UTC): $(date -u +%FT%TZ)"
  echo "cpu: $(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2-)"
  echo "kernel: $(uname -a)"
  echo "compiler: $CCBIN"; "$CCBIN" --version | sed 's/^/  /'
  echo "valgrind: $VP/bin/valgrind ($("$VP/bin/valgrind" --version)) + KyberSlash varlat patch 20240730"
  echo "source dir: $D"
  case "$TARGET" in
    hqcv5.1-*)    echo "source commit: 06567ccbad10580d78dd7863b15d23f41076d57f (tag v5.1.0)" ;;
    hqcv5.1.1-*)  echo "source commit: 0b97cb0c70eed06fe1763eeb9b9ef301574b9e8f (v5.1.1)" ;;
    hqcv511lane-*) echo "source commit: 0b97cb0c70eed06fe1763eeb9b9ef301574b9e8f (v5.1.1) + results/phase3/lane_ct_opaque.patch" ;;
  esac
  echo "reed_muller.c sha256: $(sha256sum "$D/src/x86_64/avx256/reed_muller.c" | cut -d' ' -f1)"
  echo "target: $TARGET  optset: $OPTSET  extra defs: ${HARNESS_EXTRA_DEFS:-none}"
  echo "build: $CMD"
} > "$OUT/build.txt"
lscpu > "$OUT/lscpu.txt"
T0=$(date +%s)
if ! $CMD >> "$OUT/build.txt" 2>&1; then echo "BUILD FAILED" >> "$OUT/build.txt"; echo "BUILD FAILED $TARGET $CC $OPTSET"; exit 3; fi
T1=$(date +%s)
sha256sum "$B/harness" >> "$OUT/build.txt"
for PH in none keygen encaps decaps; do
  "$VP/bin/valgrind" --tool=memcheck --track-origins=yes --num-callers=40 --error-limit=no \
    --xml=yes --xml-file="$OUT/$PH.xml" --log-file="$OUT/$PH.log" "$B/harness" "$PH" > "$OUT/$PH.stdout" 2>&1 || true
  python3 -I "$ROOT/tools/vg_summarize.py" "$OUT/$PH.xml" "$HOME/hqc_build" > "$OUT/$PH.tsv"
  python3 -I "$ROOT/tools/vg_summarize.py" "$OUT/$PH.xml" "$HOME/hqc_build" --agg > "$OUT/$PH.agg.tsv"
  printf '%-24s %-9s %-6s %-7s branch=%-3s memidx=%-3s varlat=%-3s other=%-3s  %s\n' "$TARGET" "$CC" "$OPTSET" "$PH" \
    "$(grep -c '^branch' "$OUT/$PH.tsv" || true)" "$(grep -c '^memidx' "$OUT/$PH.tsv" || true)" \
    "$(grep -c '^varlat' "$OUT/$PH.tsv" || true)" "$(grep -c '^other' "$OUT/$PH.tsv" || true)" "$(tr '\n' ' ' < "$OUT/$PH.stdout")"
done
echo "seconds: build=$((T1 - T0)) valgrind=$(( $(date +%s) - T1 ))" >> "$OUT/build.txt"
