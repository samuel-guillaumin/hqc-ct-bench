#!/bin/bash
# Phase 1, step 2: check which of the validated apt packages are installed.
for p in clang-18 gcc-14 bzip2 autoconf automake cmake; do
  v=$(dpkg-query -W -f='${Status} ${Version}' "$p" 2>/dev/null)
  case "$v" in "install ok installed"*) echo "$p: installed ${v#install ok installed }";; *) echo "$p: NOT installed";; esac
done
