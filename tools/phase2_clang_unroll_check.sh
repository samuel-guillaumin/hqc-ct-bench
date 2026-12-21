#!/bin/bash
# Phase 2: what does Clang do with -funroll-all-loops (the spec option, GCC-only in the spec)?
# (1) diagnostics printed; (2) is the .text of every v5.1 hqc-1 object identical with and without the option?
# Usage: phase2_clang_unroll_check.sh OUTFILE CC [CC...]
set -uo pipefail
OUTF="$1"; shift
S="$HOME/hqc_build/src/hqc-v5.1.0"; V=hqc-1
W="$HOME/hqc_build/unrollcheck"; rm -rf "$W"; mkdir -p "$W"
{
for C in "$@"; do
  echo "== $C: diagnostics for -funroll-all-loops"
  echo 'int f(int*a,int n){int s=0;for(int i=0;i<n;i++)s+=a[i];return s;}' > "$W/t.c"
  $C -O3 -funroll-all-loops -Wall -Wextra -c "$W/t.c" -o "$W/t.o" 2>&1 || echo "(error)"
  for impl in ref avx; do
    if [ $impl = ref ]; then
      SRCS="$(ls $S/src/common/*.c $S/src/ref/*.c) $S/lib/fips202/fips202.c"
      INC="-I$S/src/common -I$S/src/common/$V -I$S/src/ref -I$S/src/ref/$V -I$S/lib/fips202"; M=""
    else
      SRCS="$(ls $S/src/common/*.c $S/src/x86_64/common/*.c $S/src/x86_64/common/$V/*.c $S/src/x86_64/avx256/*.c $S/src/x86_64/avx256/$V/*.c) $S/lib/fips202/fips202.c"
      INC="-I$S/src/common -I$S/src/common/$V -I$S/src/x86_64/common -I$S/src/x86_64/common/$V -I$S/src/x86_64/avx256 -I$S/src/x86_64/avx256/$V -I$S/lib/fips202"; M="-mavx -mavx2 -mpclmul"
    fi
    same=0; diff=0
    for src in $SRCS; do
      b="$W/$(basename "$C")-$impl-$(echo "$src" | md5sum | cut -c1-8)"
      $C -O3 -std=c99 $M $INC -c "$src" -o "$b.a.o" && $C -O3 -std=c99 -funroll-all-loops $M $INC -c "$src" -o "$b.b.o" 2>/dev/null
      objcopy -O binary --only-section='.text*' "$b.a.o" "$b.a.t"; objcopy -O binary --only-section='.text*' "$b.b.o" "$b.b.t"
      if cmp -s "$b.a.t" "$b.b.t"; then same=$((same+1)); else diff=$((diff+1)); fi
    done
    echo "$C $impl: -O3 vs -O3 -funroll-all-loops: identical .text in $same objects, different in $diff"
  done
done
} 2>&1 | tee "$OUTF"
