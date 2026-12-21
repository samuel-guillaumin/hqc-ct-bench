#!/bin/bash
# Phase 2, step 2: download GCC 15.2.0 and 16.2.0 release tarballs + detached signatures from ftp.gnu.org,
# check size, SHA-512 (against the published sha512.sum) and GPG signature, record SHA-256.
# Approved by Samuel on 2026-12-04. Nothing is installed by this script.
# Usage: phase2_fetch_gcc.sh OUTDIR
set -euo pipefail
OUT="$1"; mkdir -p "$OUT"
D="$HOME/hqc_build/gcc-dl"; mkdir -p "$D"; cd "$D"
declare -A SIZE=([15.2.0]=101056276 [16.2.0]=107200820)
# SHA-512 copied from https://gcc.gnu.org/pub/gcc/releases/gcc-X/sha512.sum (read on 2026-12-04)
declare -A SHA512=(
  [15.2.0]=89047a2e07bd9da265b507b516ed3635adb17491c7f4f67cf090f0bd5b3fc7f2ee6e4cc4008beef7ca884b6b71dffe2bb652b21f01a702e17b468cca2d10b2de
  [16.2.0]=c51c30ca7422d0cbecf504b2e0f33c3aca31e0f90a76b65217f465163fa6fa17b3f5de39e145c47e5bab90ac0ce7fff3b03c8d553ae36e01faaea5a50f8648d1
)
# Fingerprints of the GCC release-signing keys listed on https://gcc.gnu.org/mirrors.html (read on 2026-12-04)
ALLOWED="B215C1633BCA0477615F1B35A5B3A004745C015A B3C42148A44E6983B3E4CC0793FA9B1AB75C61B8 90AA470469D3965A87A5DCB494D03953902C9419 80F98B2E0DAB6C8281BDF541A7C8C3B2F71EDF1C 7F74F97C103468EE5D750B583AB00996FC26A641 33C235A34C46AA3FFB293709A328C3A2C3C45C06 D3A93CAD751C2AF4F8C7AD516C35B99309B5FA62"
export GNUPGHOME="$HOME/hqc_build/gnupg-gcc"; mkdir -p -m 700 "$GNUPGHOME"
LOG="$OUT/gcc_downloads.txt"; : > "$LOG"
for v in 15.2.0 16.2.0; do
  for f in gcc-$v.tar.xz gcc-$v.tar.xz.sig; do
    [ -f "$f" ] || curl -sSfL -o "$f" "https://ftp.gnu.org/gnu/gcc/gcc-$v/$f"
  done
  [ -f "sha512.sum.$v" ] || curl -sSfL -o "sha512.sum.$v" "https://ftp.gnu.org/gnu/gcc/gcc-$v/sha512.sum" || echo "(no sha512.sum on ftp.gnu.org)" > "sha512.sum.$v"
  {
    echo "=== gcc-$v (https://ftp.gnu.org/gnu/gcc/gcc-$v/)"
    echo "size: $(stat -c %s gcc-$v.tar.xz) (expected ${SIZE[$v]})"
    echo "sha256: $(sha256sum gcc-$v.tar.xz | cut -d' ' -f1)"
    echo "sha512: $(sha512sum gcc-$v.tar.xz | cut -d' ' -f1)"
    echo "sha512 expected (gcc.gnu.org sha512.sum read 2026-12-04): ${SHA512[$v]}"
    echo "sha512.sum served by ftp.gnu.org:"; cat "sha512.sum.$v"
  } >> "$LOG"
  [ "$(stat -c %s gcc-$v.tar.xz)" = "${SIZE[$v]}" ] || { echo "SIZE MISMATCH $v" | tee -a "$LOG"; exit 1; }
  [ "$(sha512sum gcc-$v.tar.xz | cut -d' ' -f1)" = "${SHA512[$v]}" ] || { echo "SHA512 MISMATCH $v" | tee -a "$LOG"; exit 1; }
  echo "size and sha512: OK" >> "$LOG"
  # which key signed it?
  KEYID=$(gpg --list-packets "gcc-$v.tar.xz.sig" 2>/dev/null | grep -oE 'keyid [0-9A-F]+' | head -1 | cut -d' ' -f2)
  echo "signature issuer keyid: $KEYID" >> "$LOG"
  FPR=""
  for a in $ALLOWED; do case "$a" in *"$KEYID") FPR="$a";; esac; done
  if [ -z "$FPR" ]; then echo "signer $KEYID NOT in the mirrors.html list" | tee -a "$LOG"; exit 1; fi
  echo "issuer matches allowed fingerprint: $FPR" >> "$LOG"
  gpg --batch --keyserver hkps://keyserver.ubuntu.com --recv-keys "$FPR" >> "$LOG" 2>&1
  gpg --batch --fingerprint "$FPR" >> "$LOG" 2>&1
  if gpg --batch --status-fd 1 --verify "gcc-$v.tar.xz.sig" "gcc-$v.tar.xz" >> "$LOG" 2>&1; then
    echo "GPG: GOOD signature" >> "$LOG"
  else
    echo "GPG: VERIFICATION FAILED" | tee -a "$LOG"; exit 1
  fi
done
cat "$LOG"
