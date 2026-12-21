#!/bin/bash
# Phase 2, step 2: read-only probe of what building GCC from source needs on this WSL (nothing installed).
echo "== disk (home)"; df -h "$HOME" | tail -1
echo "== cpu"; nproc; grep -m1 'model name' /proc/cpuinfo
echo "== mem"; free -g | head -2
echo "== packages (dpkg-query)"
for p in libgmp-dev libmpfr-dev libmpc-dev libisl-dev flex bison m4 make gawk xz-utils gnupg curl wget texinfo zlib1g-dev libzstd-dev g++-13 build-essential; do
  printf '%-15s %s\n' "$p" "$(dpkg-query -W -f='${Status} ${Version}' "$p" 2>/dev/null || echo 'not installed')"
done
echo "== existing ~/opt"; ls -1 "$HOME/opt" 2>/dev/null
echo "== gpg"; gpg --version | head -1
echo "== gcc installs known to clang-18"; ls -1 /usr/lib/gcc/x86_64-linux-gnu/
echo "== exact sizes (HTTP HEAD only, nothing downloaded)"
for v in 15.2.0 16.2.0; do
  for f in gcc-$v.tar.xz gcc-$v.tar.xz.sig; do
    for base in https://ftp.gnu.org/gnu/gcc https://gcc.gnu.org/pub/gcc/releases; do
      L=$(curl -sIL "$base/gcc-$v/$f" | grep -iE '^(HTTP|content-length|last-modified)' | tr -d '\r' | tr '\n' ' ')
      echo "$base/gcc-$v/$f : $L"
    done
  done
done
