#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to the first commit of 2026
HONGGFUZZ_STABLE_HASH=dfbbb38d7694277e4860fe13fcd3fa304eb8e8d5

git clone --no-checkout https://github.com/google/honggfuzz.git "$FUZZER/repo"
git -C "$FUZZER/repo" checkout $HONGGFUZZ_STABLE_HASH

# NOTE: the former inline patch for linux/trace.c (fixing the "clang Diagnostic"
# _Pragma spelling) was dropped: upstream now uses the correct
# "clang diagnostic" pragmas.
