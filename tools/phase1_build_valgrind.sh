#!/bin/bash
# Phase 1, step 2: record toolchain versions, then build Valgrind 3.22.0 + KyberSlash varlat patch 20240730
# into ~/opt/valgrind-3.22.0-varlat (the distro Valgrind is left untouched).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase1/tooling"
B="$HOME/hqc_build"
SRC="$B/valgrind-3.22.0"
PREFIX="$HOME/opt/valgrind-3.22.0-varlat"
PATCH="$B/varlat-patch-20240730/valgrind-varlat-patch-20240730/valgrind-3.22.0-varlat.patch"
mkdir -p "$OUT"

{
  echo "date (UTC): $(date -u +%FT%TZ)"
  echo "kernel: $(uname -r)"; grep -m1 'model name' /proc/cpuinfo
  . /etc/os-release; echo "os: $PRETTY_NAME"
  for c in gcc gcc-13 gcc-14 clang-18 cmake make; do
    if command -v "$c" >/dev/null; then echo "$c: $("$c" --version | head -1)"; else echo "$c: NOT INSTALLED"; fi
  done
  echo "/usr/bin/valgrind (distro, unpatched): $(/usr/bin/valgrind --version)"
  echo "--- dpkg"
  dpkg-query -W -f='${Package} ${Version}\n' gcc-13 gcc-14 clang-18 llvm-18 libclang-common-18-dev cmake bzip2 autoconf automake valgrind libc6 libc6-dbg binutils 2>/dev/null || true
} > "$OUT/toolchain_versions.txt"
cat "$OUT/toolchain_versions.txt"

if [ ! -x "$PREFIX/bin/valgrind" ]; then
  rm -rf "$SRC"   # only our own fresh extraction under ~/hqc_build
  tar -xjf "$B/downloads/valgrind-3.22.0.tar.bz2" -C "$B"
  cd "$SRC"
  # The patch headers use 'memcheck.orig/...' vs 'memcheck/...' paths: -p1 from the source root.
  patch -p1 --dry-run < "$PATCH"
  patch -p1 < "$PATCH"
  ./configure --prefix="$PREFIX" > "$OUT/valgrind_configure.log" 2>&1
  make -j"$(nproc)" > "$OUT/valgrind_make.log" 2>&1
  make install > "$OUT/valgrind_install.log" 2>&1
fi
echo "patched valgrind: $("$PREFIX/bin/valgrind" --version) at $PREFIX/bin/valgrind" | tee -a "$OUT/toolchain_versions.txt"
grep -n 'VALGRIND_ENABLE_TIMECOP_MODE' "$PREFIX/include/valgrind/memcheck.h" | tee -a "$OUT/toolchain_versions.txt"
