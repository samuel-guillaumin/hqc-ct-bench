#!/bin/bash
# Phase 3: one line per configuration from results/phase3/bench: B alerts (branch at reed_muller.c lane lines,
# decaps run), row/group alerts, other decaps alerts, functional result and taint control.
# Usage: phase3_table.sh > results/phase3/table.txt
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BENCH="$ROOT/results/phase3/bench"
printf '%-24s %-16s %-10s %-10s %-10s %-34s %s\n' target config B_lane B_count row+group other_decaps "decaps: ss match | taint(ct,ss,sk)" none_alerts
for d in "$BENCH"/*/*/; do
  T=$(basename "$(dirname "$d")"); C=$(basename "$d")
  A="$d/decaps.agg.tsv"; [ -f "$A" ] || continue
  # lane lines: 234-235 upstream (232-233 in v5.1.0), 234-236 in the patched copy
  case "$T" in hqcv5.1-*) LANE='reed_muller.c:(231|232|233)$' ;; *) LANE='reed_muller.c:(234|235|236)$' ;; esac
  case "$T" in hqcv5.1-*) RG='reed_muller.c:(185|186|187|188|189|223|224|225)$' ;; *) RG='reed_muller.c:(188|189|190|226|227|228)$' ;; esac
  BL=$(awk -F'\t' -v p="$LANE" '$1=="branch" && $3 ~ p {print $3}' "$A" | sed 's#.*/##' | sort -u | tr '\n' ' ')
  BC=$(awk -F'\t' -v p="$LANE" '$1=="branch" && $3 ~ p {s+=$4} END{print s+0}' "$A")
  RGC=$(awk -F'\t' -v p="$RG" 'NR>1 && $3 ~ p {s+=$4} END{print s+0}' "$A")
  OTH=$(awk -F'\t' -v p="$LANE" -v q="$RG" 'NR>1 && $3 !~ p && $3 !~ q {print $2}' "$A" | sort -u | tr '\n' ',' )
  M=$(grep -o 'shared_secrets_match=[01]' "$d/decaps.stdout" | cut -d= -f2)
  TE=$(grep -o 'ct=[0-9]* ss_enc=[0-9]*' "$d/encaps.stdout" | tr -d 'a-z_=' | tr ' ' '/')
  TK=$(grep -o ' sk=[0-9]*' "$d/keygen.stdout" | tr -d ' sk=')
  NONE=$(($(wc -l < "$d/none.agg.tsv") - 1))
  printf '%-24s %-16s %-10s %-10s %-10s %-34s match=%s | %s,%s  %s\n' "$T" "$C" "${BL:-none}" "$BC" "$RGC" "${OTH:--}" "$M" "$TE" "$TK" "$NONE"
done
