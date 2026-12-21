#!/bin/bash
# Phase 1, step 2: inspect the Valgrind signature and the patch archive before use.
set -uo pipefail
D="$HOME/hqc_build/downloads"
P="$HOME/hqc_build/varlat-patch-20240730"
cd "$D"
echo "### gpg: $(command -v gpg && gpg --version | head -1)"
echo "### signature packet (issuer key)"
gpg --list-packets valgrind-3.22.0.tar.bz2.asc 2>&1 | grep -E 'keyid|issuer|digest algo|created' || true
echo "### patch archive listing"
tar -tzvf valgrind-varlat-patch-20240730.tar.gz
mkdir -p "$P"
tar -xzf valgrind-varlat-patch-20240730.tar.gz -C "$P" --no-same-owner
echo "### extracted to $P"
find "$P" -type f -exec sh -c 'printf "%s  %s bytes  sha256 %s\n" "$1" "$(stat -c %s "$1")" "$(sha256sum "$1" | cut -d" " -f1)"' _ {} \;
