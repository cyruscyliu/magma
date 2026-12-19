#!/bin/bash
set -e

# Prepare apt (Ubuntu 24.04 uses deb822 sources)
sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources

apt-get update && \
    apt-get install -y wget apt-transport-https git unzip build-essential \
            libtool libtool-bin gdb automake autoconf bison flex python3 \
            clang-14 llvm-14-dev dotnet-sdk-8.0
apt-get build-dep -y qemu

# QEMU 2.10 (built by Eclipser's Instrumentor) requires Python 2, which is not
# packaged on Ubuntu 24.04: build it from source and expose it as `python`.
wget -q https://www.python.org/ftp/python/2.7.18/Python-2.7.18.tgz -O /tmp/Python-2.7.18.tgz
tar -xzf /tmp/Python-2.7.18.tgz -C /tmp
(cd /tmp/Python-2.7.18 && ./configure --prefix=/opt/python2 && make -j $(nproc) && make install)
ln -sf /opt/python2/bin/python2.7 /usr/local/bin/python
rm -rf /tmp/Python-2.7.18 /tmp/Python-2.7.18.tgz

update-alternatives \
  --install /usr/lib/llvm              llvm             /usr/lib/llvm-14  20 \
  --slave   /usr/bin/llvm-config       llvm-config      /usr/bin/llvm-config-14  \
    --slave   /usr/bin/llvm-ar           llvm-ar          /usr/bin/llvm-ar-14 \
    --slave   /usr/bin/llvm-as           llvm-as          /usr/bin/llvm-as-14 \
    --slave   /usr/bin/llvm-bcanalyzer   llvm-bcanalyzer  /usr/bin/llvm-bcanalyzer-14 \
    --slave   /usr/bin/llvm-c-test       llvm-c-test      /usr/bin/llvm-c-test-14 \
    --slave   /usr/bin/llvm-cov          llvm-cov         /usr/bin/llvm-cov-14 \
    --slave   /usr/bin/llvm-diff         llvm-diff        /usr/bin/llvm-diff-14 \
    --slave   /usr/bin/llvm-dis          llvm-dis         /usr/bin/llvm-dis-14 \
    --slave   /usr/bin/llvm-dwarfdump    llvm-dwarfdump   /usr/bin/llvm-dwarfdump-14 \
    --slave   /usr/bin/llvm-extract      llvm-extract     /usr/bin/llvm-extract-14 \
    --slave   /usr/bin/llvm-link         llvm-link        /usr/bin/llvm-link-14 \
    --slave   /usr/bin/llvm-mc           llvm-mc          /usr/bin/llvm-mc-14 \
    --slave   /usr/bin/llvm-nm           llvm-nm          /usr/bin/llvm-nm-14 \
    --slave   /usr/bin/llvm-objdump      llvm-objdump     /usr/bin/llvm-objdump-14 \
    --slave   /usr/bin/llvm-ranlib       llvm-ranlib      /usr/bin/llvm-ranlib-14 \
    --slave   /usr/bin/llvm-readobj      llvm-readobj     /usr/bin/llvm-readobj-14 \
    --slave   /usr/bin/llvm-rtdyld       llvm-rtdyld      /usr/bin/llvm-rtdyld-14 \
    --slave   /usr/bin/llvm-size         llvm-size        /usr/bin/llvm-size-14 \
    --slave   /usr/bin/llvm-stress       llvm-stress      /usr/bin/llvm-stress-14 \
    --slave   /usr/bin/llvm-symbolizer   llvm-symbolizer  /usr/bin/llvm-symbolizer-14 \
    --slave   /usr/bin/llvm-tblgen       llvm-tblgen      /usr/bin/llvm-tblgen-14

update-alternatives \
  --install /usr/bin/clang                 clang                  /usr/bin/clang-14     20 \
  --slave   /usr/bin/clang++               clang++                /usr/bin/clang++-14 \
  --slave   /usr/bin/clang-cpp             clang-cpp              /usr/bin/clang-cpp-14
