#!/bin/bash
# Phase 2: working copies under ~/hqc_build/src (impls/ is never modified).
# Runs the Phase 1 extraction (witnesses) then adds HQC v5.1.0.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$HOME/hqc_build/src"
bash "$ROOT/tools/phase1_extract_sources.sh" > /dev/null
if [ ! -d "$S/hqc-v5.1.0" ]; then
  mkdir -p "$S/hqc-v5.1.0"
  git -C "$ROOT/impls/hqc-official" archive --format=tar 06567ccbad10580d78dd7863b15d23f41076d57f | tar -x -C "$S/hqc-v5.1.0"
  echo "git archive hqc-official@06567ccb -> $S/hqc-v5.1.0"
fi
# Unmerged fix branch 56-fix-defects-in-rm-find_peaks (commit 85777a69, after v5.1): control target for the fix
if [ ! -d "$S/hqc-fix-85777a69" ]; then
  mkdir -p "$S/hqc-fix-85777a69"
  git -C "$ROOT/impls/hqc-official" archive --format=tar 85777a6933af6884a89e9dae318de55997d59784 | tar -x -C "$S/hqc-fix-85777a69"
  echo "git archive hqc-official@85777a69 -> $S/hqc-fix-85777a69"
fi
ls -1 "$S"
