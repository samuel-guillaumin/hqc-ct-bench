#!/bin/bash
# Phase 3, root cause of finding B, evidence for the pass found by phase3_bisect_clang.sh ("X86 cmov Conversion"):
#  (1) LLVM IR at the end of the middle-end (-S -emit-llvm): how the mask is represented (select / and);
#  (2) assembly of the minimal reproducer one pass BEFORE "X86 cmov Conversion" and with all passes;
#  (3) the same with the pass disabled (-mllvm -x86-cmov-converter=false): jcc count on the reproducer AND on the
#      real HQC v5.1.1 reed_muller.c (lane lines 234-235).
# Usage: phase3_cmov_evidence.sh > results/phase3/root-cause/cmov_conversion_evidence.txt
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/tools/phase3/repro/lane_select.c"
S="$HOME/hqc_build/src/hqc-v5.1.1"; RM="$S/src/x86_64/avx256/reed_muller.c"
INC="-I$S/src/common -I$S/src/common/hqc-1 -I$S/src/x86_64/common -I$S/src/x86_64/common/hqc-1 -I$S/src/x86_64/avx256"
W="$HOME/hqc_build/cmov_evidence"; mkdir -p "$W"
AVXF="-mavx -mavx2 -mbmi -mpclmul"
jcc() { objdump -d --no-show-raw-insn -M intel "$1" | awk '/\tj[a-z]+ / && !/\tjmp /{n++} END{print n+0}'; }
lanejcc() { objdump -d -l --no-show-raw-insn "$1" | awk '/reed_muller\.c:[0-9]+/{cur=($0 ~ /reed_muller\.c:(234|235)( |$)/); next} cur && /\tj[a-z]+ / && !/\tjmp /{n++} END{print n+0}'; }
fn() { objdump -d --no-show-raw-insn -M intel "$1" | awk '/<lane_select>:/{p=1} p&&/^$/{exit} p'; }
echo "date (UTC): $(date -u +%FT%TZ)"
for CC in clang-18 clang-20; do
  echo; echo "################ $($CC --version | head -1)"
  "$CC" -std=c99 -O1 $AVXF -mllvm -opt-bisect-limit=-1 -c "$SRC" -o "$W/x.o" 2> "$W/$CC.passes"
  K=$(grep -n 'X86 cmov Conversion' "$W/$CC.passes" | head -1 | sed 's/.*running pass (\([0-9]*\)).*/\1/')
  echo "## (1) LLVM IR after the middle-end, -O1 (function body)"
  "$CC" -std=c99 -O1 $AVXF -S -emit-llvm "$SRC" -o - | awk '/define .*lane_select/{p=1} p; p&&/^}/{exit}'
  echo "## (2a) asm, -O1, opt-bisect-limit=$((K-1)) (everything up to, but not including, X86 cmov Conversion = pass $K): jcc=$( "$CC" -std=c99 -O1 $AVXF -mllvm -opt-bisect-limit=$((K-1)) -c "$SRC" -o "$W/b.o"; jcc "$W/b.o")"
  fn "$W/b.o"
  echo "## (2b) asm, -O1, all passes: jcc=$("$CC" -std=c99 -O1 $AVXF -c "$SRC" -o "$W/a.o"; jcc "$W/a.o")"
  fn "$W/a.o"
  echo "## (3) pass disabled with -mllvm -x86-cmov-converter=false"
  for O in O1 Oz; do
    "$CC" -std=c99 -$O $AVXF -mllvm -x86-cmov-converter=false -c "$SRC" -o "$W/d.o" 2> "$W/d.err" || cat "$W/d.err"
    "$CC" -std=c99 -g -$O $AVXF $INC -c "$RM" -o "$W/rm.o"
    "$CC" -std=c99 -g -$O $AVXF -mllvm -x86-cmov-converter=false $INC -c "$RM" -o "$W/rm_d.o"
    echo "  -$O: repro jcc=$(jcc "$W/d.o") (1 = loop test only) ; v5.1.1 reed_muller.c lane-line jcc: default=$(lanejcc "$W/rm.o") disabled=$(lanejcc "$W/rm_d.o")"
  done
done
