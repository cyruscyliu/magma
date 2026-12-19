#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to latest HEAD (no 2026 commits; repo last active before 2026)
DDFUZZ_STABLE_HASH=319f702e9a2317970d829e458ec6d035f0aeb134

git clone --no-checkout https://github.com/elManto/DDFuzz "$FUZZER/repo"
git -C "$FUZZER/repo" checkout $DDFUZZ_STABLE_HASH

# Fix: port the LLVM passes to LLVM >= 14 (LLVM 9 is not packaged on Ubuntu noble):
#  - include llvm/Pass.h explicitly (ModulePass is no longer pulled in transitively)
#  - IRBuilder::CreateLoad/CreateGEP now require an explicit pointee type
for f in afl-llvm-pass.so.cc ddg_instr.cpp; do
  sed -i -E \
    -e 's|^(#include "llvm/IR/Module.h")|\1\n#include "llvm/Pass.h"|' \
    -e 's/IRB\.CreateLoad\(([A-Za-z_][A-Za-z0-9_]*)\)/IRB.CreateLoad(\1->getType()->getPointerElementType(), \1)/g' \
    -e 's/IRB\.CreateGEP\(MapPtr,/IRB.CreateGEP(MapPtr->getType()->getPointerElementType(), MapPtr,/' \
    -e 's/^( *)MapPtr,$/\1MapPtr->getType()->getPointerElementType(), MapPtr,/' \
    -e 's/->getNumArgOperands\(\)/->arg_size()/g' \
    "$FUZZER/repo/instrumentation/$f"
done

# Fix: clang 14 dropped -fno-experimental-new-pass-manager; the legacy-PM plugins need -flegacy-pass-manager
sed -i 's/"-fno-experimental-new-pass-manager"/"-flegacy-pass-manager"/' "$FUZZER/repo/src/afl-cc.c"

# Fix: CMake-based build systems fail with duplicate (of main) or undefined references (of LLVMFuzzerTestOneInput)
sed -i '{s/^int main/__attribute__((weak)) &/}' $FUZZER/repo/utils/aflpp_driver/aflpp_driver.c
sed -i '{s/^int LLVMFuzzerTestOneInput/__attribute__((weak)) &/}' $FUZZER/repo/utils/aflpp_driver/aflpp_driver.c
cat >> $FUZZER/repo/utils/aflpp_driver/aflpp_driver.c << EOF
__attribute__((weak))
int LLVMFuzzerTestOneInput(const uint8_t *Data, size_t Size)
{
  // assert(0 && "LLVMFuzzerTestOneInput should not be implemented in afl_driver");
  return 0;
}
EOF

patch -p1 -d "$FUZZER/repo" << EOF
--- a/utils/aflpp_driver/aflpp_driver.c
+++ b/utils/aflpp_driver/aflpp_driver.c
@@ -53,7 +53,7 @@
   #include "hash.h"
 #endif

-int                   __afl_sharedmem_fuzzing = 1;
+int                   __afl_sharedmem_fuzzing = 0;
 extern unsigned int * __afl_fuzz_len;
 extern unsigned char *__afl_fuzz_ptr;

@@ -111,7 +111,8 @@ extern unsigned int * __afl_fuzz_len;
 __attribute__((weak)) int LLVMFuzzerInitialize(int *argc, char ***argv);

 // Notify AFL about persistent mode.
-static volatile char AFL_PERSISTENT[] = "##SIG_AFL_PERSISTENT##";
+// DISABLED to avoid afl-showmap misbehavior
+static volatile char AFL_PERSISTENT[] = "##SIG_AFL_NOT_PERSISTENT##";
 int                  __afl_persistent_loop(unsigned int);

 // Notify AFL about deferred forkserver.
EOF
