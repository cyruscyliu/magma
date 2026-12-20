#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to latest HEAD (no 2026 commits; repo last active before 2026)
INSTRIM_STABLE_HASH=82b56358f5f842a194e458c63c26799f0ac393d7

git clone --no-checkout https://github.com/csienslab/instrim.git \
    "$FUZZER/instrim"
git -C "$FUZZER/instrim" checkout $INSTRIM_STABLE_HASH

# Fix: CMake linker flags
cat >> "$FUZZER/instrim/CMakeLists.txt" << EOF
set(CMAKE_MODULE_LINKER_FLAGS "${CMAKE_MODULE_LINKER_FLAGS} -Wl,-z,nodelete")
EOF

# Port: InsTrim pass targeted LLVM 8 (clang-8 is not packaged on Ubuntu 24.04).
# Build against LLVM 14: C++17, versioned find_package, typed IRBuilder calls.
sed -i -e 's/find_package(LLVM 8.0/find_package(LLVM 14.0/' \
       -e 's/CMAKE_CXX_STANDARD 11/CMAKE_CXX_STANDARD 17/' \
    "$FUZZER/instrim/CMakeLists.txt"
sed -i -e 's/IRB\.CreateLoad(OldPrev)/IRB.CreateLoad(Int32Ty, OldPrev)/' \
       -e 's/IRB\.CreateLoad(CovMapPtr)/IRB.CreateLoad(PointerType::getUnqual(Int8Ty), CovMapPtr)/' \
       -e 's/IRB\.CreateGEP(MapPtr,/IRB.CreateGEP(Int8Ty, MapPtr,/' \
       -e 's/IRB\.CreateLoad(MapPtrIdx)/IRB.CreateLoad(Int8Ty, MapPtrIdx)/' \
    "$FUZZER/instrim/LLVMInsTrim.cpp"

git clone --no-checkout https://github.com/google/AFL.git "$FUZZER//afl"
git -C "$FUZZER/afl" checkout fab1ca5ed7e3552833a18fc2116d33a9241699bc
patch -d "$FUZZER/afl" -p1 < "$FUZZER/instrim/afl-fuzzer.patch"

# Port: same typed IRBuilder API change in AFL's own LLVM pass, and clang>=13
# needs -flegacy-pass-manager to run -load'ed legacy passes.
sed -i -e 's/IRB\.CreateLoad(AFLPrevLoc)/IRB.CreateLoad(Int32Ty, AFLPrevLoc)/' \
       -e 's/IRB\.CreateLoad(AFLMapPtr)/IRB.CreateLoad(PointerType::getUnqual(Int8Ty), AFLMapPtr)/' \
       -e 's/IRB\.CreateGEP(MapPtr,/IRB.CreateGEP(Int8Ty, MapPtr,/' \
       -e 's/IRB\.CreateLoad(MapPtrIdx)/IRB.CreateLoad(Int8Ty, MapPtrIdx)/' \
    "$FUZZER/afl/llvm_mode/afl-llvm-pass.so.cc"
sed -i 's|^#include "llvm/Support/Debug.h"|#include "llvm/Pass.h"\n&|' \
    "$FUZZER/afl/llvm_mode/afl-llvm-pass.so.cc"
sed -i 's|^  cc_params\[cc_par_cnt++\] = "-Qunused-arguments";|  cc_params[cc_par_cnt++] = "-flegacy-pass-manager";\n&|' \
    "$FUZZER/afl/llvm_mode/afl-clang-fast.c"

cp "$FUZZER/src/afl_driver.cpp" "$FUZZER/afl/afl_driver.cpp"
