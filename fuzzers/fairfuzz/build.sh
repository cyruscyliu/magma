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
# AFL_NO_X86=1 skips the afl-clang self-test, which gives a false negative with
# modern clang (-O3 folds the test-instr.c branch into a select). LLVM mode is
# what Magma uses. The same applies to llvm_mode's test_build, hence "-o test_build".
CC=clang AFL_NO_X86=1 make -j $(nproc)
CC=clang make -j $(nproc) -C llvm_mode -o test_build

# compile afl_driver.cpp
"./afl-clang-fast++" $CXXFLAGS -std=c++11 -c "afl_driver.cpp" -fPIC -o "$OUT/afl_driver.o"
