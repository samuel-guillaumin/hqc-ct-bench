#!/bin/bash
# Phase 2, step 2: build GCC VERSION from the verified tarball (phase2_fetch_gcc.sh) into ~/opt/gcc-VERSION.
# Default 3-stage bootstrap, C and C++ only, no multilib. Uses the system GMP/MPFR/MPC (apt, installed by Samuel).
# Usage: phase2_build_gcc.sh VERSION LOGDIR
set -euo pipefail
V="$1"; LOGD="$2"; mkdir -p "$LOGD"
MAJ="${V%%.*}"
D="$HOME/hqc_build/gcc-dl"
SRC="$HOME/hqc_build/gcc-src/gcc-$V"; BLD="$HOME/hqc_build/gcc-build/gcc-$V"; PREFIX="$HOME/opt/gcc-$V"
mkdir -p "$(dirname "$SRC")" "$BLD"
[ -d "$SRC" ] || tar -xJf "$D/gcc-$V.tar.xz" -C "$(dirname "$SRC")"
cd "$BLD"
CONF="$SRC/configure --prefix=$PREFIX --enable-languages=c,c++ --disable-multilib --program-suffix=-$MAJ --with-pkgversion=hqc-bench-from-gnu-source"
{ echo "date (UTC): $(date -u +%FT%TZ)"; echo "host compiler: $(gcc --version | head -1)"; echo "configure: $CONF"; } > "$LOGD/gcc-$V.build.txt"
$CONF > "$LOGD/gcc-$V.configure.log" 2>&1
T0=$(date +%s)
make -j16 > "$LOGD/gcc-$V.make.log" 2>&1
make install > "$LOGD/gcc-$V.install.log" 2>&1
{ echo "build+install seconds: $(( $(date +%s) - T0 ))"; echo "finished (UTC): $(date -u +%FT%TZ)"
  "$PREFIX/bin/gcc-$MAJ" --version | head -1; "$PREFIX/bin/gcc-$MAJ" -v 2>&1 | tail -3
  echo "bootstrap compare:"; grep -iE 'Comparing stages|Comparison successful|Bootstrap comparison failure' "$LOGD/gcc-$V.make.log" || echo "(no comparison line found)"
} >> "$LOGD/gcc-$V.build.txt"
cat "$LOGD/gcc-$V.build.txt"
