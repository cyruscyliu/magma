#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to the first commit of 2026
COMPLIER_RT_STABLE_HASH=c2c787c16f5d0b78decc46b963214283465b6342

git clone --no-checkout https://github.com/llvm/llvm-project.git "$FUZZER/repo"
git -C "$FUZZER/repo" checkout $COMPLIER_RT_STABLE_HASH