#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to latest HEAD (no 2026 commits; repo last active before 2026)
ECLIPSER_STABLE_HASH=ba1d7a55c168f7c19ecceb788a81ea07c2625e45

git clone --no-checkout https://github.com/SoftSec-KAIST/Eclipser.git "$FUZZER/eclipser"
git -C "$FUZZER/eclipser" checkout $ECLIPSER_STABLE_HASH
# Expose the pinned clone under the conventional fuzzers/<name>/repo path
ln -sfn eclipser "$FUZZER/repo"
cp "$FUZZER/src/standalone_driver.cpp" "$FUZZER/eclipser/standalone_driver.cpp"

# Fix: QEMU 2.10 auto-detects glusterfs from the build-dep headers and its
# block/gluster.c does not compile against the current glusterfs API.
sed -i 's/--disable-vnc \\$/--disable-vnc --disable-glusterfs \\/' \
    "$FUZZER/eclipser/Instrumentor/build_qemu_x86.sh" \
    "$FUZZER/eclipser/Instrumentor/build_qemu_x64.sh"

git clone --depth 1 https://github.com/google/AFL.git "$FUZZER/afl"

# Port llvm_mode to LLVM 14 (upstream AFL is archived at 2021; clang-9 is no
# longer packaged): include llvm/Pass.h, use the typed IRBuilder
# CreateLoad/CreateGEP overloads, and request the legacy pass manager so the
# -Xclang -load plugin is still run by clang (llvm_mode's test_build needs it).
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
