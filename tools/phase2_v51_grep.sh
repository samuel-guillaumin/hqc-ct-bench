#!/bin/bash
# Read-only grep in tag v5.1.0 of the official clone (git grep on the commit, no checkout).
# Usage: phase2_v51_grep.sh PATTERN [PATHSPEC...]
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
P="$1"; shift
[ $# -eq 0 ] && set -- src lib
git -C "$ROOT/impls/hqc-official" grep -nE -e "$P" 06567ccbad10580d78dd7863b15d23f41076d57f -- "$@"
