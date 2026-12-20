#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

if [ ! -d "$FUZZER/repo" ]; then
    echo "fetch.sh must be executed first."
    exit 1
fi

cd "$FUZZER/repo"
# Upstream builds with -Werror and currently has an unused static function
# (mangle.c: mangle_UseValueAt); keep Makefile's default CFLAGS and relax it.
# Pass CFLAGS via the environment (not the make command line) so the Makefile's
# own `CFLAGS += ...` still applies.
CC=clang CXX=clang++ \
CFLAGS="-O3 -mtune=native -funroll-loops -Wno-error=unused-function" \
    make -j $(nproc)
