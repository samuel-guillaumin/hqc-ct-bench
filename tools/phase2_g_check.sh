#!/bin/bash
# Phase 2: does -g change the generated code? For each compiler, compile every source file of v5.1 hqc-1 (ref with the
# 'spec' options, avx256 with the 'spec' options) to an object with and without -g, and compare the executable
# sections (.text*) byte for byte (objcopy -O binary). Read-only on the sources.
# Usage: phase2_g_check.sh OUTFILE CC [CC...]
set -uo pipefail
OUTF="$1"; shift
S="$HOME/hqc_build/src/hqc-v5.1.0"
W="$HOME/hqc_build/gcheck"; rm -rf "$W"; mkdir -p "$W"
ccpath() { case "$1" in gcc-15) echo "$HOME/opt/gcc-15.2.0/bin/gcc-15";; gcc-16) echo "$HOME/opt/gcc-16.2.0/bin/gcc-16";; *) echo "$1";; esac; }
{
echo "date (UTC): $(date -u +%FT%TZ)"
for CC in "$@"; do
  C="$(ccpath "$CC")"
  for impl in ref avx; do
    V=hqc-1
    if [ $impl = ref ]; then
      SRCS="$(ls $S/src/common/*.c $S/src/ref/*.c) $S/lib/fips202/fips202.c"
      INC="-I$S/src/common -I$S/src/common/$V -I$S/src/ref -I$S/src/ref/$V -I$S/lib/fips202"
      F="-O3 -funroll-all-loops -std=c99"
    else
      SRCS="$(ls $S/src/common/*.c $S/src/x86_64/common/*.c $S/src/x86_64/common/$V/*.c $S/src/x86_64/avx256/*.c $S/src/x86_64/avx256/$V/*.c) $S/lib/fips202/fips202.c"
      INC="-I$S/src/common -I$S/src/common/$V -I$S/src/x86_64/common -I$S/src/x86_64/common/$V -I$S/src/x86_64/avx256 -I$S/src/x86_64/avx256/$V -I$S/lib/fips202"
      F="-O3 -funroll-all-loops -std=c99 -mavx -mavx2 -mpclmul"
    fi
    same=0; diff=0; difflist=""
    for src in $SRCS; do
      b="$W/$CC-$impl-$(echo "$src" | md5sum | cut -c1-8)"
      $C $F $INC -c "$src" -o "$b.nog.o" 2>/dev/null && $C $F -g $INC -c "$src" -o "$b.g.o" 2>/dev/null || { echo "$CC $impl build error on $src"; continue; }
      for x in nog g; do
        objcopy -O binary --only-section='.text*' "$b.$x.o" "$b.$x.text"
      done
      if cmp -s "$b.nog.text" "$b.g.text"; then same=$((same+1)); else diff=$((diff+1)); difflist="$difflist ${src#$S/}"; fi
    done
    echo "$CC $impl ($F): identical .text in $same objects, different in $diff${difflist:+ :$difflist}"
  done
done
} | tee "$OUTF"
