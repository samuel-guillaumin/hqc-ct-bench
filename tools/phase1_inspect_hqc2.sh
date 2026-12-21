#!/bin/bash
# Phase 1, step 1: read CHANGELOG/README and post-v5.1 commits without checkout.
set -uo pipefail
R="$(cd "$(dirname "$0")/.." && pwd)/impls/hqc-official"
g() { git -C "$R" "$@"; }
echo "### CHANGELOG @ v5.1.0"; g show v5.1.0:CHANGELOG
echo; echo "### packaging/utils/CHANGELOG.md @ v5.1.0"; g show v5.1.0:packaging/utils/CHANGELOG.md
echo; echo "### README.md @ v5.1.0"; g show v5.1.0:README.md
echo; echo "### commit 85777a69 (branch 56-fix-defects-in-rm-find_peaks)"; g show --stat --format=fuller 85777a6933af6884a89e9dae318de55997d59784
echo; echo "### diff 85777a69"; g show --format= 85777a6933af6884a89e9dae318de55997d59784
echo; echo "### commit 1197d4ac (arm branch) stat"; g show --stat --format=fuller 1197d4ac1f7a102af5992bce593731bfdf17b485
echo; echo "### compile flags @ v5.1.0 (CMakeLists.txt)"; g show v5.1.0:CMakeLists.txt
echo; echo "### src tree @ v5.1.0"; g ls-tree -r --name-only v5.1.0 src lib | head -200
