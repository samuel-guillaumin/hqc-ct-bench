#!/bin/bash
# Phase 1, step 3: make working copies of every target under ~/hqc_build/src (impls/ is never modified).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
S="$HOME/hqc_build/src"
Z="$ROOT/impls/hqc-archive-submissions/archive_submissions.zip"
mkdir -p "$S"
ex() { # inner prefix dest
  [ -d "$S/$3" ] && { echo "exists: $3"; return; }
  python3 -I "$ROOT/tools/zip_extract.py" "$Z" "$1" "$2" "$S/$3"
}
ga() { # repo commit subpath dest
  [ -d "$S/$4" ] && { echo "exists: $4"; return; }
  mkdir -p "$S/$4"
  # $3 is intentionally unquoted: it may hold several space-separated paths.
  git -C "$ROOT/impls/$1" archive --format=tar "$2" $3 | tar -x -C "$S/$4"
  echo "git archive $1@$2 ${3:-.} -> $S/$4"
}
# HQC R4 optimized (AVX2), before the DaS patch, and the patched one (control)
ex hqc-submission_2023-04-30.zip Optimized_Implementation/hqc-128 r4-2023-04-30-opt-hqc128
ex hqc-submission_2024-02-23.zip Optimized_Implementation/hqc-128 r4-2024-02-23-opt-hqc128
# HQC R4 reference (C++/NTL): the row "NIST R4" of Lai et al. Table 2. Both packages are byte-identical.
ex hqc-submission_2023-04-30.zip Reference_Implementation/hqc-128 r4-2023-04-30-ref-hqc128
ex hqc-submission_2024-02-23.zip Reference_Implementation/hqc-128 r4-2024-02-23-ref-hqc128
# PQClean at 2cc6471 (CTGREP's commit; HQC unchanged since 2024-12-10)
ga PQClean 2cc64716044832eea747234ddbffc06746ab815d "crypto_kem/hqc-128 common" pqclean-2cc6471
# "Latest" of Lai et al. = 2025-08-22 = tag v5.0.0
ga hqc-official f46e54222ffb76706678a9ec8a43cd2188a12ab1 "" hqc-v5.0.0
# Kyber reference: vulnerable (before KyberSlash fixes) and fixed
ga kyber 4ecce06d584a4e7cecc42f141aadae39b8431b06 ref kyber-4ecce06
ga kyber 272125f6acc8e8b6850fd68ceb901a660ff48196 ref kyber-272125f
ls -1 "$S"
