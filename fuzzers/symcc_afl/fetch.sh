#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to latest HEAD (no 2026 commits; repo last active before 2026)
AFL_STABLE_HASH=61037103ae3722c8060ff7082994836a794f978e

git clone --no-checkout https://github.com/google/AFL.git "$FUZZER/afl"
git -C "$FUZZER/afl" checkout $AFL_STABLE_HASH

# Port llvm_mode to LLVM 14 (upstream AFL is archived at 2021; clang-9 is no
# longer packaged): include llvm/Pass.h, use the typed IRBuilder
# CreateLoad/CreateGEP overloads, and request the legacy pass manager so the
# -Xclang -load plugin is still run by clang.
patch -p1 -d "$FUZZER/afl" <<'EOF_AFL_LLVM14'
--- a/llvm_mode/afl-clang-fast.c
+++ b/llvm_mode/afl-clang-fast.c
@@ -133,6 +133,7 @@ static void edit_params(u32 argc, char** argv) {
   cc_params[cc_par_cnt++] = "-sanitizer-coverage-block-threshold=0";
 #endif
 #else
+  cc_params[cc_par_cnt++] = "-flegacy-pass-manager";
   cc_params[cc_par_cnt++] = "-Xclang";
   cc_params[cc_par_cnt++] = "-load";
   cc_params[cc_par_cnt++] = "-Xclang";
--- a/llvm_mode/afl-llvm-pass.so.cc
+++ b/llvm_mode/afl-llvm-pass.so.cc
@@ -39,6 +39,7 @@
 #include <unistd.h>

 #include "llvm/ADT/Statistic.h"
+#include "llvm/Pass.h"
 #include "llvm/IR/IRBuilder.h"
 #include "llvm/IR/LegacyPassManager.h"
 #include "llvm/IR/Module.h"
@@ -131,20 +132,20 @@ bool AFLCoverage::runOnModule(Module &M) {

       /* Load prev_loc */

-      LoadInst *PrevLoc = IRB.CreateLoad(AFLPrevLoc);
+      LoadInst *PrevLoc = IRB.CreateLoad(IRB.getInt32Ty(), AFLPrevLoc);
       PrevLoc->setMetadata(M.getMDKindID("nosanitize"), MDNode::get(C, None));
       Value *PrevLocCasted = IRB.CreateZExt(PrevLoc, IRB.getInt32Ty());

       /* Load SHM pointer */

-      LoadInst *MapPtr = IRB.CreateLoad(AFLMapPtr);
+      LoadInst *MapPtr = IRB.CreateLoad(PointerType::get(Int8Ty, 0), AFLMapPtr);
       MapPtr->setMetadata(M.getMDKindID("nosanitize"), MDNode::get(C, None));
       Value *MapPtrIdx =
-          IRB.CreateGEP(MapPtr, IRB.CreateXor(PrevLocCasted, CurLoc));
+          IRB.CreateGEP(Int8Ty, MapPtr, IRB.CreateXor(PrevLocCasted, CurLoc));

       /* Update bitmap */

-      LoadInst *Counter = IRB.CreateLoad(MapPtrIdx);
+      LoadInst *Counter = IRB.CreateLoad(Int8Ty, MapPtrIdx);
       Counter->setMetadata(M.getMDKindID("nosanitize"), MDNode::get(C, None));
       Value *Incr = IRB.CreateAdd(Counter, ConstantInt::get(Int8Ty, 1));
       IRB.CreateStore(Incr, MapPtrIdx)
EOF_AFL_LLVM14
cp "$FUZZER/src/afl_driver.cpp" "$FUZZER/afl/afl_driver.cpp"

git clone --no-checkout https://github.com/eurecom-s3/symcc.git "$FUZZER/symcc"
git -C "$FUZZER/symcc" checkout 82151a62e3b702a2c699ca4d8ef91d3bf9beeb2b

git -C "$FUZZER/symcc" submodule init
git -C "$FUZZER/symcc" submodule update

# Ubuntu 24.04 has no python2; QSYM's codegen scripts are py2/py3 compatible.
sed -i 's/COMMAND python2 /COMMAND python3 /' \
    "$FUZZER/symcc/runtime/qsym_backend/CMakeLists.txt"

# LLVM >= 13 removed the std::string-returning APInt/APSInt::toString members
# used by the QSYM backend; use the llvm::toString() free function instead.
QSYM_PINTOOL="$FUZZER/symcc/runtime/qsym_backend/qsym/qsym/pintool"
sed -i -e 's/i->From()\.toString(10)/llvm::toString(i->From(), 10, i->From().isSigned())/' \
       -e 's/i->To()\.toString(10)/llvm::toString(i->To(), 10, i->To().isSigned())/' \
    "$QSYM_PINTOOL/third_party/llvm/range.h"
sed -i 's/value_\.toString(\([0-9]*\), false)/llvm::toString(value_, \1, false)/' \
    "$QSYM_PINTOOL/expr.h" "$QSYM_PINTOOL/codegen/expr.cpp"
# llvm::toString() lives in StringExtras.h; expr.h includes range.h first
sed -i 's|^#include <llvm/ADT/APSInt.h>|&\n#include <llvm/ADT/StringExtras.h>|' \
    "$QSYM_PINTOOL/third_party/llvm/range.h"

git clone --no-checkout https://github.com/Z3Prover/z3.git "$FUZZER/z3"
git -C "$FUZZER/z3" checkout 897cbf347bcf73ac986d50636b15f09968130880

git clone --depth 1 -b release/11.x \
    https://github.com/llvm/llvm-project.git "$FUZZER/llvm"
