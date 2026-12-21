#!/bin/bash
# Phase 3: do the minimal reproducers (tools/phase3/repro/*.c) give the same conditional jumps as the full
# reed_muller.c? Counts conditional jumps (jcc, not jmp) in the function, with and without -DOPAQUE.
# Usage: phase3_repro_min.sh > results/phase3/root-cause/repro_min.txt
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
R="$ROOT/tools/phase3/repro"; W="$HOME/hqc_build/repro_min"; mkdir -p "$W"
AVXF="-mavx -mavx2 -mbmi -mpclmul"
echo "date (UTC): $(date -u +%FT%TZ)"
for c in clang-18 clang-20 gcc-13 gcc-14 "$HOME/opt/gcc-15.2.0/bin/gcc-15" "$HOME/opt/gcc-16.2.0/bin/gcc-16"; do echo "$(basename $c): $($c --version | head -1)"; done
jcc() { objdump -d --no-show-raw-insn -M intel "$1" | awk '/\tj[a-z]+ / && !/\tjmp /{n++} END{print n+0}'; }
printf '\n%-14s %-9s %-5s %-8s %-8s\n' file cc opt jcc jcc_OPAQUE
for f in lane_select group_select; do
  for CC in clang-18 clang-20 gcc-13 gcc-14 "$HOME/opt/gcc-15.2.0/bin/gcc-15" "$HOME/opt/gcc-16.2.0/bin/gcc-16"; do
    B=$(basename "$CC")
    for O in O0 O1 O2 O3 Os Oz spec; do
      case "$O" in Oz) case "$B" in clang*) F="-Oz $AVXF";; *) continue;; esac ;;
                   spec) F="-O3 -funroll-all-loops -mavx -mavx2 -mpclmul" ;; *) F="-$O $AVXF" ;; esac
      o="$W/$f-$B-$O.o"
      $CC -std=c99 $F -c "$R/$f.c" -o "$o" 2>/dev/null || { echo "$f $B $O BUILD_ERROR"; continue; }
      $CC -std=c99 $F -DOPAQUE -c "$R/$f.c" -o "$o.opq" 2>/dev/null
      printf '%-14s %-9s %-5s %-8s %-8s\n' "$f" "$B" "$O" "$(jcc "$o")" "$(jcc "$o.opq")"
    done
  done
done
echo
echo "Note: a non-unrolled loop keeps one jcc for its own exit test (public). Data-dependent jumps = jcc above that."
