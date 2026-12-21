#!/bin/bash
# Phase 3: static proxy (as tools/recheck_v511_lane.sh, left untouched) applied to a given HQC source tree:
# count conditional jumps attributed (objdump -l debug lines) to
#   group selection (find_peaks, CT_OPAQUE mask, bits 4-6)   : GL..GL+2
#   row selection   (i == message / 16, transform rows)      : RL..RL+2
#   lane selection  (i == message % 16, lanes[i], bit 7)     : LL..LL+NL  (NL=1 upstream, 2 with CT_OPAQUE line)
# and the .text size of reed_muller.o. hqc-1 headers (find_peaks is common to hqc-1/3/5).
# Usage: phase3_recheck_lane.sh SRC_DIR NAME     (objects kept in ~/hqc_build/repro_phase3/NAME)
set -uo pipefail
S="$1"; NAME="$2"
F_SRC="$S/src/x86_64/avx256/reed_muller.c"
W="$HOME/hqc_build/repro_phase3/$NAME"; rm -rf "$W"; mkdir -p "$W"
GL=$(grep -n 'int CT_VOLATILE message_mask' "$F_SRC" | cut -d: -f1)
RL=$(grep -n 'message_mask = (-(int64_t)(i == message / 16))' "$F_SRC" | cut -d: -f1)
LL=$(grep -n 'message_mask = (-(int32_t)(i == message % 16))' "$F_SRC" | cut -d: -f1)
LE=$(grep -n 'result |= message_mask & lanes\[i\];' "$F_SRC" | cut -d: -f1)
echo "date (UTC): $(date -u +%FT%TZ)"
echo "source: $F_SRC  sha256=$(sha256sum "$F_SRC" | cut -d' ' -f1)"
echo "group-lines=$GL-$((GL+2))  row-lines=$RL-$((RL+2))  lane-lines=$LL-$LE"
AVXF="-mavx -mavx2 -mbmi -mpclmul"
INC="-I$S/src/common -I$S/src/common/hqc-1 -I$S/src/x86_64/common -I$S/src/x86_64/common/hqc-1 -I$S/src/x86_64/avx256"
lines() { local a=$1 b=$2 r=""; for ((k=a;k<=b;k++)); do r="$r${r:+|}$k"; done; echo "$r"; }
count() { # file, line regex
  awk -v pat="reed_muller.c:($2)( |\$)" '
    /reed_muller\.c:[0-9]+/ { cur = ($0 ~ pat); next }
    cur && $0 ~ /\tj[a-z]+ / && $0 !~ /\tjmp / { n++ }
    END { print n+0 }' "$1"; }
for CC in clang-18 clang-20 "$HOME/opt/gcc-15.2.0/bin/gcc-15" "$HOME/opt/gcc-16.2.0/bin/gcc-16" gcc-13; do
  B=$(basename "$CC")
  for O in O0 O1 O2 O3 Os Oz spec; do
    case "$O" in
      Oz) case "$B" in clang*) F="-Oz $AVXF";; *) continue;; esac ;;
      spec) F="-O3 -funroll-all-loops -mavx -mavx2 -mpclmul" ;;
      *) F="-$O $AVXF" ;;
    esac
    o="$W/$B-$O.o"
    if ! "$CC" -std=c99 -g $F $INC -c "$F_SRC" -o "$o" 2>"$o.err"; then printf '%-9s %-5s BUILD ERROR\n' "$B" "$O"; continue; fi
    objdump -d -l --no-show-raw-insn "$o" > "$o.asm"
    TEXT=$(size -A "$o" | awk '$1==".text"{print $2}')
    printf '%-9s %-5s jcc@group=%s jcc@row=%s jcc@lane=%s text=%s  %s\n' "$B" "$O" \
      "$(count "$o.asm" "$(lines $GL $((GL+2)))")" "$(count "$o.asm" "$(lines $RL $((RL+2)))")" \
      "$(count "$o.asm" "$(lines $LL $LE)")" "$TEXT" "$F"
  done
done
