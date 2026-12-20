#!/bin/bash
set -e

##
# Pre-requirements:
# - env TARGET: path to target work dir
# - env OUT: path to directory where artifacts are stored
# - env CC, CXX, FLAGS, LIBS, etc...
##

if [ ! -d "$TARGET/repo" ]; then
    echo "fetch.sh must be executed first."
    exit 1
fi

# build the libpng library
cd "$TARGET/repo"
autoreconf -f -i
./configure --with-libpng-prefix=MAGMA_ --disable-shared
make -j${MAX_JOBS:-$(nproc)} clean
make -j${MAX_JOBS:-$(nproc)} libpng16.la

cp .libs/libpng16.a "$OUT/"

# build libpng_read_fuzzer.
# The upstream harness includes nalloc.h, an allocation/IO fault injector that
# interposes libc (malloc, read, write, recv, send) and does not link against
# recent glibc (__send). Magma needs deterministic behaviour, so compile it out:
# pre-define its include guard and stub the three entry points the harness uses.
$CXX $CXXFLAGS -std=c++11 -I. \
     -DNALLOC_H_ '-Dnalloc_init(x)=' '-Dnalloc_start(x,y)=' '-Dnalloc_end()=' \
     contrib/oss-fuzz/libpng_read_fuzzer.cc \
     -o $OUT/libpng_read_fuzzer \
     $LDFLAGS .libs/libpng16.a $LIBS $LIB_FUZZING_ENGINE -lz
# --- gen-patch harness: png_image_read_fuzzer ---
$CXX $CXXFLAGS -std=c++11 -I. \
     $TARGET/src/png_image_read_fuzzer.cc \
     -o $OUT/png_image_read_fuzzer \
     $LDFLAGS .libs/libpng16.a $LIBS $LIB_FUZZING_ENGINE -lz
# --- gen-patch harness: png_transform_read_fuzzer ---
$CXX $CXXFLAGS -std=c++11 -I. \
     $TARGET/src/png_transform_read_fuzzer.cc \
     -o $OUT/png_transform_read_fuzzer \
     $LDFLAGS .libs/libpng16.a $LIBS $LIB_FUZZING_ENGINE -lz
