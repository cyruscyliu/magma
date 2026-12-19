#!/bin/bash
set -e

##
# Pre-requirements:
# - env FUZZER: path to fuzzer work dir
##

# Currently points to latest HEAD (no 2026 commits; repo last active before 2026)
ANGORA_STABLE_HASH=6b46c8553970a71de42c0d274d166876ef478b51

git clone --no-checkout https://github.com/AngoraFuzzer/Angora "$FUZZER/repo"
git -C "$FUZZER/repo" checkout $ANGORA_STABLE_HASH

# glibc >= 2.33 no longer declares/exports __xstat, __fxstat and __lxstat for
# linking; call the regular stat/fstat/lstat from the DFSan custom wrappers.
sed -i \
    -e 's/__xstat(vers, path, buf)/stat(path, buf)/' \
    -e 's/__fxstat(vers, fd, buf)/fstat(fd, buf)/' \
    -e 's/__lxstat(vers, path, buf)/lstat(path, buf)/' \
    "$FUZZER/repo/llvm_mode/external_lib/io_func.c"

cp "$FUZZER/src/angora_driver.c" "$FUZZER/repo/angora_driver.c"
