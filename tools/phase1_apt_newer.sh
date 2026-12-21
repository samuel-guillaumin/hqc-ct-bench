#!/bin/bash
# Record whether newer compilers are available from the configured apt sources (read-only).
lsb_release -ds
for p in gcc-15 gcc-16 clang-19 clang-20; do
  echo "== $p"
  apt-cache policy "$p"
  if apt-cache show "$p" >/dev/null 2>&1; then echo "available"; else echo "not in configured apt sources"; fi
done
