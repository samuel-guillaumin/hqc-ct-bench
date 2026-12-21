#!/bin/bash
# List unique alert sites (class function file:line) per -O level for TARGET/CC, excluding the control run.
# Usage: phase1_sites.sh TARGET CC
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
for O in O0 O1 O2 O3 Os; do
  d="$ROOT/results/phase1/repro/$1/$2-$O"
  echo "== $1 $2 -$O"
  for ph in keygen encaps decaps; do
    tail -n +2 "$d/$ph.agg.tsv" | awk -F'\t' -v ph="$ph" '{n=split($3,a,"/"); print "  " $1, $2, a[n], "[" $5 "]"}'
  done | sort -u
done
