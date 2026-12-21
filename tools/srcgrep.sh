#!/bin/bash
# Read-only grep in the working copies under ~/hqc_build/src.  Usage: srcgrep.sh SUBDIR PATTERN [CONTEXT]
cd "$HOME/hqc_build/src/$1" && grep -rnE -C "${3:-0}" -- "$2" .
