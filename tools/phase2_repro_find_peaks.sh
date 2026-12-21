#!/bin/bash
# Phase 2: minimal static reproducer for the compiler-introduced branches in find_peaks (avx256 reed_muller.c).
# Compiles ONLY src/x86_64/avx256/reed_muller.c (hqc-1 headers) of v5.1.0 and of the unmerged fix 85777a69,
# with each compiler and option set, then counts the conditional jumps (j<cc>, excluding jmp) that the debug line
# table attributes to the masked selections of find_peaks:
#   v5.1 : lines 187-188 (row group, bits 4-6) and 231-232 (lane, bit 7 sign)  [Dong & Guo's construction]
#   fix  : lines 188-190 and 234-235 (same statements, shifted by the lines the fix adds; 233 is the loop header)
# This is a static proxy: a jcc under these lines may still be a public loop test; Valgrind decides.
# Detection only (no attack code). Usage: phase2_repro_find_peaks.sh OUTFILE CC [CC...]
set -uo pipefail
OUTF="$1"; shift
W="$HOME/hqc_build/repro_fp"; rm -rf "$W"; mkdir -p "$W"
ccpath() { case "$1" in gcc-15) echo "$HOME/opt/gcc-15.2.0/bin/gcc-15";; gcc-16) echo "$HOME/opt/gcc-16.2.0/bin/gcc-16";; *) echo "$1";; esac; }
AVXF="-mavx -mavx2 -mbmi -mpclmul"
{
echo "date (UTC): $(date -u +%FT%TZ)"
printf '%-9s %-6s %-5s %-14s %-14s %s\n' CC OPTSET TREE "jcc@group-sel" "jcc@lane-sel" "flags"
for CC in "$@"; do
  C="$(ccpath "$CC")"
  case "$CC" in clang-*) FAM=clang ;; *) FAM=gcc ;; esac
  for O in O0 O1 O2 O3 Os Oz spec cmake; do
    case "$O" in
      Oz) [ $FAM = clang ] || continue; F="-Oz $AVXF" ;;
      spec) F="-O3 -funroll-all-loops -mavx -mavx2 -mpclmul" ;;
      cmake) if [ $FAM = clang ]; then F="-O3 -funroll-loops $AVXF"; else F="-O3 -funroll-all-loops $AVXF"; fi ;;
      *) F="-$O $AVXF" ;;
    esac
    for TREE in v5.1 fix; do
      if [ $TREE = v5.1 ]; then S="$HOME/hqc_build/src/hqc-v5.1.0"; L1="187|188"; L2="231|232"
      else S="$HOME/hqc_build/src/hqc-fix-85777a69"; L1="188|189|190"; L2="234|235"; fi
      INC="-I$S/src/common -I$S/src/common/hqc-1 -I$S/src/x86_64/common -I$S/src/x86_64/common/hqc-1 -I$S/src/x86_64/avx256"
      o="$W/$CC-$O-$TREE.o"
      if ! $C -std=c99 -g $F $INC -c "$S/src/x86_64/avx256/reed_muller.c" -o "$o" 2>"$o.err"; then
        printf '%-9s %-6s %-5s %s\n' "$CC" "$O" "$TREE" "BUILD ERROR"; continue; fi
      objdump -d -l --no-show-raw-insn "$o" > "$o.asm"
      # current source line -> count conditional jumps under it
      count() { awk -v pat="reed_muller.c:($1)( |\$)" '
        /reed_muller\.c:[0-9]+/ { cur = ($0 ~ pat) ; next }
        /^[^ \t]/ && !/^ / && /\(\):$/ { next }
        cur && $0 ~ /\tj[a-z]+ / && $0 !~ /\tjmp / { n++ }
        END { print n+0 }' "$o.asm"; }
      printf '%-9s %-6s %-5s %-14s %-14s %s\n' "$CC" "$O" "$TREE" "$(count "$L1")" "$(count "$L2")" "$F"
    done
  done
done
} | tee "$OUTF"
