#!/bin/bash
# Phase 3, root cause of finding A with GCC: in which GCC pass does the group-selection mask of find_peaks
# (HQC v5.1.0 avx256 reed_muller.c:185-189) become a conditional jump?
# Compiles the real file (hqc-1 headers) with the spec flags and -fdump-tree-all -fdump-rtl-all, then, for each
# dump in pass order, counts conditional jumps that test the result of a ptestz (vptest): in GIMPLE, an
# "if (" within 4 lines after a __builtin_ia32_ptestz256 call; in RTL, the number of jump_insn with if_then_else.
# Then checks candidate passes by disabling them (-fdisable-<pass>) and counting jcc attributed to lines 185-189.
# Usage: phase3_gcc_dumps.sh GCC  (e.g. ~/opt/gcc-15.2.0/bin/gcc-15) -> stdout
set -uo pipefail
CC="${1:-$HOME/opt/gcc-15.2.0/bin/gcc-15}"
S="$HOME/hqc_build/src/hqc-v5.1.0"; RM="$S/src/x86_64/avx256/reed_muller.c"
INC="-I$S/src/common -I$S/src/common/hqc-1 -I$S/src/x86_64/common -I$S/src/x86_64/common/hqc-1 -I$S/src/x86_64/avx256"
F="-std=c99 -O3 -funroll-all-loops -mavx -mavx2 -mpclmul"
W="$HOME/hqc_build/gccdumps/$(basename "$CC")"; rm -rf "$W"; mkdir -p "$W"; cd "$W"
echo "date (UTC): $(date -u +%FT%TZ)"; echo "compiler: $($CC --version | head -1)"; echo "flags: $F (spec v5.1)"
grpjcc() { objdump -d -l --no-show-raw-insn "$1" | awk '/reed_muller\.c:[0-9]+/{cur=($0 ~ /reed_muller\.c:(185|186|187|188|189)( |$)/); next} cur && /\tj[a-z]+ / && !/\tjmp /{n++} END{print n+0}'; }
$CC $F -g $INC -c "$RM" -o base.o -fdump-tree-all -fdump-rtl-all 2>/dev/null
echo "jcc on lines 185-189 (default): $(grpjcc base.o)"
echo
echo "## GIMPLE dumps: number of 'if (' within 4 lines after a ptestz256 call (changes only)"
prev=""
for d in $(ls base.c.*t.* 2>/dev/null | sort -t. -k3,3n); do
  n=$(awk '/__builtin_ia32_ptestz256/{w=4; next} w>0{ if ($0 ~ /if \(/) c++; w-- } END{print c+0}' "$d")
  [ "$n" != "$prev" ] && echo "  $d : $n"; prev=$n
done
echo "## RTL dumps: number of conditional jump_insn (if_then_else) (changes only)"
prev=""
for d in $(ls base.c.*r.* 2>/dev/null | sort -t. -k3,3n); do
  n=$(grep -c 'if_then_else' "$d")
  [ "$n" != "$prev" ] && echo "  $d : $n"; prev=$n
done
echo
echo "## GIMPLE of the group selection just before and after forwprop2 (first unrolled iteration: lines after the 1st ptestz256 whose result feeds message)"
B=$(ls base.c.*t.* | sort -t. -k3,3n | awk '/forwprop2/{print prev; exit} {prev=$0}')
for d in "$B" base.c.*t.forwprop2; do
  echo "### $d"
  # the group loop is fully unrolled by cunrolli: print the region around the occurrences of the constant 0x70 / 112 (initial message)
  awk '/__builtin_ia32_ptestz256/{c++} c>=1 && c<=12 && /(ptestz256|message|_mask|>> 15|&|\^|if \(|goto|<bb )/{print; n++} n>70{exit}' "$d"
done
echo
echo "## Candidate passes disabled one at a time (jcc on lines 185-189)"
for p in tree-phiopt1 tree-phiopt2 tree-phiopt3 tree-phiopt4 tree-ifcombine tree-ifcvt tree-isel tree-forwprop1 tree-forwprop2 tree-forwprop3 tree-forwprop4 tree-vrp1 tree-vrp2 tree-dom2 tree-dom3 tree-threadfull1 tree-threadfull2 tree-cunroll tree-cunrolli rtl-ce1 rtl-ce2 rtl-ce3; do
  if $CC $F -g $INC -c "$RM" -o "d_$p.o" -fdisable-$p 2>"d_$p.err"; then echo "  -fdisable-$p : $(grpjcc d_$p.o)"; else echo "  -fdisable-$p : build error ($(head -c 120 d_$p.err))"; fi
done
