#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to latest HEAD (no 2026 commits; repo last active before 2026)
PARMESAN_STABLE_HASH=fac580130146c07a2a0f82a24dfe0704e1851ab3

git clone --no-checkout https://github.com/vusec/parmesan "$FUZZER/repo"
git -C "$FUZZER/repo" checkout $PARMESAN_STABLE_HASH

# Use Angora version of gen_library_abilist.sh script (because it handles
# numbered .so extensions properly)
wget -O "$FUZZER/repo/tools/gen_library_abilist.sh" \
    https://raw.githubusercontent.com/AngoraFuzzer/Angora/master/tools/gen_library_abilist.sh

cp "$FUZZER/src/angora_driver.c" "$FUZZER/repo/angora_driver.c"

# glibc >= 2.33 no longer declares/exports __xstat, __fxstat and __lxstat;
# call the (now real) stat, fstat and lstat functions instead.
sed -i \
    -e 's/int ret = __xstat(vers, /int ret = stat(/' \
    -e 's/int ret = __fxstat(vers, /int ret = fstat(/' \
    -e 's/int ret = __lxstat(vers, /int ret = lstat(/' \
    "$FUZZER/repo/llvm_mode/external_lib/io_func.c"
