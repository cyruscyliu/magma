#!/bin/bash
set -e

apt-get update && \
    apt-get install -y make build-essential git wget \
    python3-pip python3-dev python-is-python3 wget zlib1g-dev libtinfo-dev

# The prebuilt LLVM 7.0.1 binaries link against libtinfo.so.5 (with the
# NCURSES_TINFO_5.0.19991023 symbol version), which is no longer packaged on
# Ubuntu 24.04. Install the last packaged build from the 22.04 (jammy) archive.
wget -q -O /tmp/libtinfo5.deb \
    http://archive.ubuntu.com/ubuntu/pool/universe/n/ncurses/libtinfo5_6.3-2ubuntu0.4_amd64.deb
dpkg -i /tmp/libtinfo5.deb
rm -f /tmp/libtinfo5.deb

# Installl CMake from Kitware apt repository
wget -O - https://apt.kitware.com/keys/kitware-archive-latest.asc 2>/dev/null | \
    gpg --dearmor - | \
    tee /usr/share/keyrings/kitware-archive-keyring.gpg >/dev/null
echo 'deb [signed-by=/usr/share/keyrings/kitware-archive-keyring.gpg] https://apt.kitware.com/ubuntu/ bionic main' | \
    tee /etc/apt/sources.list.d/kitware.list >/dev/null
apt-get update && \
    apt-get install -y cmake

# Adapted from parmesan/build/install_tools.sh (because it needs to be run as root)
pip3 install --break-system-packages wllvm

wget -qO- https://go.dev/dl/go1.19.1.linux-amd64.tar.gz | tar xz -C /usr/local/ --strip-components=1

# Install gllvm
export GOPATH="/opt/go"
mkdir -p $GOPATH
go install github.com/SRI-CSL/gllvm/cmd/...@latest
