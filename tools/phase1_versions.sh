#!/bin/bash
# Phase 1: record the exact toolchain versions (re-runnable).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/results/phase1/tooling/toolchain_versions.txt"
{
  echo "date (UTC): $(date -u +%FT%TZ)"
  echo "kernel: $(uname -r)"; grep -m1 'model name' /proc/cpuinfo
  . /etc/os-release; echo "os: $PRETTY_NAME"
  for c in gcc gcc-13 gcc-14 clang-18 cmake make objdump; do
    if command -v "$c" >/dev/null; then echo "$c: $("$c" --version | head -1)"; else echo "$c: NOT INSTALLED"; fi
  done
  echo "/usr/bin/valgrind (distro, unpatched): $(/usr/bin/valgrind --version)"
  echo "patched valgrind: $("$HOME/opt/valgrind-3.22.0-varlat/bin/valgrind" --version) at $HOME/opt/valgrind-3.22.0-varlat/bin/valgrind"
  echo "--- dpkg"
  dpkg-query -W -f='${Package} ${Version}\n' gcc-13 gcc-14 clang-18 llvm-18 libclang-rt-18-dev cmake bzip2 valgrind libc6 libc6-dbg binutils 2>/dev/null || true
} > "$OUT"
cat "$OUT"
