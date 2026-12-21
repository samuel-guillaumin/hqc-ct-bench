#!/bin/bash
# Re-check (2026-12-21) of findings A/B on HQC v5.1.1 (0b97cb0c), avx256 reed_muller.c, hqc-1 headers.
# Static proxy, same method as phase2_repro_find_peaks.sh: count conditional jumps attributed (debug lines) to
#   group selection (message_mask, bits 4-6) and lane selection (message_mask & lanes[i], bit 7).
# Detection only. Usage: recheck_v511_lane.sh
set -uo pipefail
S="$HOME/hqc_build/src/hqc-v5.1.1"
F_SRC="$S/src/x86_64/avx256/reed_muller.c"
W="$HOME/hqc_build/repro_v511"; rm -rf "$W"; mkdir -p "$W"
# line numbers taken from the file itself
GL=$(grep -n 'int CT_VOLATILE message_mask' "$F_SRC" | cut -d: -f1)
LL=$(grep -n 'int32_t message_mask = (-(int32_t)(i == message % 16))' "$F_SRC" | cut -d: -f1)
echo "date (UTC): $(date -u +%FT%TZ)"
echo "source: $F_SRC  group-line=$GL (+2)  lane-line=$LL (+1)"
AVXF="-mavx -mavx2 -mbmi -mpclmul"
INC="-I$S/src/common -I$S/src/common/hqc-1 -I$S/src/x86_64/common -I$S/src/x86_64/common/hqc-1 -I$S/src/x86_64/avx256"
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
    printf '%-9s %-5s jcc@group=%s jcc@lane=%s  %s\n' "$B" "$O" \
      "$(count "$o.asm" "$GL|$((GL+1))|$((GL+2))")" "$(count "$o.asm" "$LL|$((LL+1))")" "$F"
  done
done
