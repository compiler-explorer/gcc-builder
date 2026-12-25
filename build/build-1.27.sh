#!/bin/bash

set -ex

# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

ROOT=$(pwd)
VERSION=$1
if [[ "$VERSION" != "1.27" ]]; then
    echo "Wrong version"
    exit 1
fi

FULLNAME=gcc-${VERSION}
setOutput "$2"
echo "ce-build-output:${OUTPUT}"

STAGING_DIR=/opt/compiler-explorer/gcc-${VERSION}

MAJOR=1
MAJOR_MINOR=1.27

GCC_URL=https://gcc.gnu.org/pub/gcc/old-releases/gcc-${MAJOR}/gcc-${MAJOR_MINOR}.tar.bz2
GPLUSPLUS_URL=https://gcc.gnu.org/pub/gcc/old-releases/gcc-${MAJOR}/g++-${MAJOR_MINOR}.0.tar.bz2

# “unload the tapes”
curl -L ${GCC_URL} | tar jxf -
curl -L ${GPLUSPLUS_URL} | tar jxf -

applyPatchesAndConfig gcc${MAJOR_MINOR} gcc-${MAJOR_MINOR}
applyPatchesAndConfig g++${MAJOR_MINOR} src-g++

pushd gcc-${MAJOR_MINOR}
ln -s config-i386v.h config.h
ln -s tm-i386v.h tm.h
ln -s i386.md md
ln -s output-i386.c aux-output.c
sed -i "s|^bindir =.*|bindir = /opt/compiler-explorer/gcc-${VERSION}/bin|g" Makefile
sed -i "s|^libdir =.*|libdir = /opt/compiler-explorer/gcc-${VERSION}/lib|g" Makefile

make -j$(nproc)
make -j$(nproc) stage1
make -j$(nproc) CC=stage1/gcc CFLAGS="-Bstage1/ -Iinclude"
make -j$(nproc) install
popd

mkdir g++

pushd g++
ln -s ../src-g++/* .
ln -s ../gcc-${MAJOR_MINOR}/*.[chy] . || true
ln -s ../gcc-${MAJOR_MINOR}/*.def . || true
ln -s ../gcc-${MAJOR_MINOR}/*.md . || true
ln -s ../gcc-${MAJOR_MINOR}/move-if-change . || true
ln -s ../gcc-${MAJOR_MINOR}/config-i386v.h config.h || true
ln -s ../gcc-${MAJOR_MINOR}/tm-i386v.h tm.h || true
ln -s ../gcc-${MAJOR_MINOR}/i386.md md || true
ln -s ../gcc-${MAJOR_MINOR}/output-i386.c aux-output.c || true

sed -i "s|^prefix =.*|prefix = /opt/compiler-explorer/gcc-${VERSION}|g" Makefile

make -j$(nproc)
make -j$(nproc) install
popd

packageOutput
