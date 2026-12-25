#!/bin/bash

set -ex

# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

ROOT=$(pwd)
VERSION=$1
URL=https://github.com/MaxKellermann/gcc.git
BRANCH=ce-${VERSION}

FULLNAME=gcc-ce-${VERSION}
setOutput "$2"
echo "ce-build-output:${OUTPUT}"

# Workaround for Ubuntu builds
export LIBRARY_PATH=/usr/lib/x86_64-linux-gnu
STAGING_DIR=$(pwd)/staging
BUILD_DIR=$(pwd)/build
SOURCE_DIR=$(pwd)/source
rm -rf ${STAGING_DIR} ${BUILD_DIR} ${SOURCE_DIR}
mkdir -p ${STAGING_DIR} ${BUILD_DIR} ${SOURCE_DIR}

# Checkout gcc
cd ${SOURCE_DIR}
git clone -q --branch ${BRANCH} --depth 1 ${URL} gcc
pushd gcc
./contrib/download_prerequisites
popd

git clone -q --depth 1 https://github.com/MaxKellermann/w32api.git
git clone -q --depth 1 https://github.com/MaxKellermann/mingwrt.git mingw
git clone -q --branch ce-2.31.1 --depth 1 https://github.com/MaxKellermann/binutils-gdb.git binutils
cp ${ROOT}/cegcc-build.sh ${SOURCE_DIR}/build.sh

cd ${BUILD_DIR}
bash ${SOURCE_DIR}/build.sh --prefix=${STAGING_DIR} -j $(nproc)

packageOutput
