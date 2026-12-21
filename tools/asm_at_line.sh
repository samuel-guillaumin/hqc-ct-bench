#!/bin/bash
# Print the disassembly (with source line annotations) around every instruction attributed to FILE:LINE.
# Usage: asm_at_line.sh BINARY FILE_BASENAME LINE [CONTEXT_LINES]
BIN="$1"; F="$2"; L="$3"; C="${4:-12}"
objdump -d -l --no-show-raw-insn "$BIN" | grep -n -E "(/|^)$F:$L( |$)" | head -5 | while IFS=: read -r n _; do
  echo "----- around objdump line $n"
  objdump -d -l --no-show-raw-insn "$BIN" | sed -n "$((n-2)),$((n+C))p"
done
