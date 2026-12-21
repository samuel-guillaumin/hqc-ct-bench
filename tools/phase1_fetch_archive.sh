#!/bin/bash
# Phase 1, step 1: download the official HQC archive of past submissions (pre-v5.0 code, incl. R4 before the 2024-02-23 Barrett patch).
# The archive is stored as-is in its own directory under impls/ and never modified.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
D="$ROOT/impls/hqc-archive-submissions"
URL="https://pqc-hqc.org/doc/archive_submissions.zip"
mkdir -p "$D"
cd "$D"
if [ ! -f archive_submissions.zip ]; then
  curl -fL --retry 3 -o archive_submissions.zip.part "$URL"
  mv archive_submissions.zip.part archive_submissions.zip
fi
{
  echo "url: $URL"
  echo "downloaded (UTC): $(date -u +%FT%TZ)"
  echo "size: $(stat -c %s archive_submissions.zip)"
  echo "sha256: $(sha256sum archive_submissions.zip | cut -d' ' -f1)"
} | tee "$ROOT/results/phase1/archive_submissions_fetch.txt"
