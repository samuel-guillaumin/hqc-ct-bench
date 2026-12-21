#!/bin/bash
# Phase 3, step 3: functional checks of the lane CT_OPAQUE fix (native runs, no Valgrind).
#  (1) KAT: build packaging/utils/helpers/main_kat.c (NIST PQCgenKAT, lib/nist-rng) against the tree, run it,
#      compare the generated PQCkemKAT_32.rsp byte for byte (cmp) with kats/x86_64/avx256/hqc-P/ of upstream v5.1.1.
#      main_kat.c also checks decaps(ct) == ss for each of the 100 vectors and exits non-zero otherwise.
#  (2) Differential test of reed_muller_decode (tools/harness/rm_decode_diff.c): same pseudo-random inputs,
#      hash of outputs must be equal between upstream and patched trees.
# Usage: phase3_kat.sh   (writes to stdout; archive with > results/phase3/kat_and_diff.txt)
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
UP="$HOME/hqc_build/src/hqc-v5.1.1"
LANE="$HOME/hqc_build/work/hqc-v5.1.1-lane-opaque"
W="$HOME/hqc_build/kat_phase3"; rm -rf "$W"; mkdir -p "$W"
AVXF="-mavx -mavx2 -mbmi -mpclmul"
# libssl-dev headers absent: tools/harness/openssl_shim declares the 6 prototypes rng.c uses; link the runtime lib.
SSLLIB=/usr/lib/x86_64-linux-gnu/libcrypto.so.3
echo "date (UTC): $(date -u +%FT%TZ)"
echo "openssl: headers = tools/harness/openssl_shim (6 prototypes), library = $SSLLIB ($(dpkg -l libssl3t64 2>/dev/null | awk '/^ii/{print $3}'))"
for c in clang-18 clang-20; do echo "$c: $($c --version | head -1)"; done
echo "reference KATs: $UP/kats/x86_64/avx256/hqc-{1,3,5}/PQCkemKAT_32.rsp"
flags() { case "$2" in
  spec) echo "-O3 -funroll-all-loops -mavx -mavx2 -mpclmul" ;;
  *)    echo "-$2 $AVXF" ;; esac; }
srcs() { local D=$1 V=$2; echo "$(ls "$D"/src/common/*.c "$D"/src/x86_64/common/*.c "$D"/src/x86_64/common/$V/*.c "$D"/src/x86_64/avx256/*.c "$D"/src/x86_64/avx256/$V/*.c) $D/lib/fips202/fips202.c"; }
incs() { local D=$1 V=$2; echo "-I$D/src/common -I$D/src/common/$V -I$D/src/x86_64/common -I$D/src/x86_64/common/$V -I$D/src/x86_64/avx256 -I$D/src/x86_64/avx256/$V -I$D/lib/fips202"; }
echo
echo "## (1) KAT  tree  variant  cc  opt  build  main_kat_rc  cmp_rsp  sha256(rsp)"
for TREE in upstream lane; do
  D=$UP; [ $TREE = lane ] && D=$LANE
  for P in 1 3 5; do V=hqc-$P
    for CC in clang-18 clang-20; do for O in O1 Oz spec; do
      d="$W/kat-$TREE-$V-$CC-$O"; mkdir -p "$d"
      CMD="$CC -std=c99 $(flags $CC $O) $(incs $D $V) -I$D/lib/nist-rng -I$ROOT/tools/harness/openssl_shim -o $d/kat $D/packaging/utils/helpers/main_kat.c $D/lib/nist-rng/rng.c $(srcs $D $V) $SSLLIB"
      if ! $CMD > "$d/build.log" 2>&1; then printf '%-8s %-6s %-9s %-5s BUILD_FAILED (%s)\n' $TREE $V $CC $O "$(head -c 200 "$d/build.log")"; continue; fi
      (cd "$d" && ./kat > run.log 2>&1); rc=$?
      if cmp -s "$d/PQCkemKAT_32.rsp" "$UP/kats/x86_64/avx256/$V/PQCkemKAT_32.rsp"; then r=IDENTICAL; else r=DIFFERENT; fi
      printf '%-8s %-6s %-9s %-5s build=ok rc=%s rsp=%s %s\n' $TREE $V $CC $O $rc $r "$(sha256sum "$d/PQCkemKAT_32.rsp" | cut -c1-16)"
    done; done
  done
done
echo
echo "## (2) reed_muller_decode differential test (100000 random codewords = 4.6M blocks for hqc-1)"
for P in 1 3 5; do V=hqc-$P
  for CC in clang-18 clang-20; do for O in O1 Oz spec; do
    line="$V $CC $O"
    for TREE in upstream lane; do
      D=$UP; [ $TREE = lane ] && D=$LANE
      b="$W/rmdiff-$TREE-$V-$CC-$O"
      $CC -std=c99 $(flags $CC $O) $(incs $D $V) -o "$b" "$ROOT/tools/harness/rm_decode_diff.c" \
         "$D/src/x86_64/avx256/reed_muller.c" 2> "$b.err" || { line="$line $TREE=BUILD_FAILED"; continue; }
      line="$line | $TREE: $("$b" 100000)"
    done
    echo "$line"
  done; done
done
