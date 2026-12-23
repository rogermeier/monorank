#!/bin/sh
# Assemble monorank.asm into monorank.hex and monorank.bin.
# Needs asm8080 (https://github.com/begoon/asm8080). If it is not on your PATH,
# point ASM at it:   ASM=~/local/bin/asm8080 ./build.sh
cd "$(dirname "$0")" || exit 1
"${ASM:-asm8080}" monorank.asm
