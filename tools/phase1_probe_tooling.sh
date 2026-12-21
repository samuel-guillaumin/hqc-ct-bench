#!/bin/bash
# Phase 1, step 2: read-only probe of what is available/needed before installing anything.
set -uo pipefail
echo "### sudo without password?"; if sudo -n true 2>/dev/null; then echo yes; else echo "no (password required)"; fi
echo "### present?"
for t in cmake ninja curl patch tar bzip2 autoconf automake libtool pkg-config; do
  printf '%s: ' "$t"; command -v "$t" >/dev/null && ("$t" --version 2>/dev/null | head -1) || echo absent
done
echo "### apt candidates"
apt-cache policy gcc-14 g++-14 clang-18 llvm-18 libc6-dbg cmake ninja-build autoconf automake libtool 2>/dev/null | grep -E '^[a-z0-9]|Installed|Candidate'
echo "### apt sources"; grep -rhE '^(deb|URIs|Suites)' /etc/apt/sources.list /etc/apt/sources.list.d/ 2>/dev/null | sort -u
echo "### apt lists age"; ls -l --time-style=+%F /var/lib/apt/lists/ 2>/dev/null | grep -m3 -i noble
echo "### clang-18 install size estimate"; apt-get -s install clang-18 gcc-14 2>/dev/null | grep -E '^Inst' | wc -l
