#!/bin/bash
# Phase 2: functional check outside Valgrind. Runs the already-built harness binaries natively (the Valgrind client
# requests are no-ops outside Valgrind) N times and counts shared_secrets_match=1, to tell a functional bug of the
# implementation from an artefact of Valgrind's emulation.
# Usage: phase2_native_match.sh N TARGET CC-OPTSET [TARGET CC-OPTSET ...]
set -uo pipefail
N="$1"; shift
VP="$HOME/opt/valgrind-3.22.0-varlat"
while [ $# -ge 2 ]; do
  T="$1"; C="$2"; shift 2
  B="$HOME/hqc_build/bin2/$T/$C/harness"
  ok=0
  for i in $(seq 1 "$N"); do "$B" none | grep -q 'shared_secrets_match=1' && ok=$((ok+1)); done
  vg=$("$VP/bin/valgrind" -q --tool=memcheck "$B" none 2>/dev/null | grep -o 'shared_secrets_match=.')
  vgn=$("$VP/bin/valgrind" -q --tool=none "$B" none 2>/dev/null | grep -o 'shared_secrets_match=.')
  printf '%-22s %-14s native: %d/%d match  | memcheck: %s | --tool=none: %s\n' "$T" "$C" "$ok" "$N" "$vg" "$vgn"
done
