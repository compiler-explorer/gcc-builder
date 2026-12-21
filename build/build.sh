#!/bin/bash

set -ex

# The Rust frontend needs cargo now (until it can build its rust deps, at some
# point, someday, eventually). Only gcc 14+ has it, so skip when cargo is
# absent (e.g. the old-glibc image used for pre-14 builds) rather than failing.
if [ -f "$HOME/.cargo/env" ]; then
    . "$HOME/.cargo/env"
fi
command -v cargo || echo "cargo not found; Rust frontend builds will be unavailable"

ROOT=$(pwd)
VERSION=$1
LANGUAGES=c,c++,fortran,ada,objc,obj-c++
PLUGINS=
BINUTILS_GITURL=https://sourceware.org/git/binutils-gdb.git
BINUTILS_VERSION=2.47
BINUTILS_REVISION=$BINUTILS_VERSION
CONFIG=""

# Defaults used for nearly every builds for recent GCC.
BOOTSTRAP_CONFIG="--disable-bootstrap"
INSTALL_TARGET=install-strip
MULTILIB_ENABLED="--enable-multilib"
WITH_ABI="--with-abi=m64"

ORIG_VERSION="${VERSION}"
VERSION=${VERSION#"assertions-"}

if [[ "${VERSION}" == main-event-trunk ]]; then
    VERSION=main-event-trunk-$(date +%Y%m%d)
    URL=https://github.com/chardan/gcc-main-event.git
    BRANCH=the-main-event
    MAJOR=16
    MAJOR_MINOR=16.2
    LANGUAGES=c,c++
    MULTILIB_ENABLED="--disable-multilib"
elif echo "${VERSION}" | grep 'embed-trunk'; then
    VERSION=embed-trunk-$(date +%Y%m%d)
    URL=https://github.com/ThePhD/gcc.git
    BRANCH=feature/embed
    MAJOR=10
    MAJOR_MINOR=10-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'thephd.dev'; then
    VERSION=thephd.dev-$(date +%Y%m%d)
    URL=https://github.com/ThePhD/gcc.git
    BRANCH=thephd.dev
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'lock3-contracts-trunk'; then
    VERSION=lock3-contracts-trunk-$(date +%Y%m%d)
    URL=https://github.com/lock3/gcc.git
    BRANCH=contracts
    MAJOR=10
    MAJOR_MINOR=10-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'lock3-contract-labels-trunk'; then
    VERSION=lock3-contract-labels-trunk-$(date +%Y%m%d)
    URL=https://github.com/lock3/gcc.git
    BRANCH=contract-labels
    MAJOR=10
    MAJOR_MINOR=10-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'contracts-nonattr'; then
    VERSION=contracts-nonattr-trunk-$(date +%Y%m%d)
    URL=https://github.com/villevoutilainen/gcc.git
    BRANCH=contracts-nonattr
    MAJOR=13
    MAJOR_MINOR=13-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'lambda-p2034'; then
    VERSION=lambda-p2034-trunk-$(date +%Y%m%d)
    URL=https://github.com/villevoutilainen/gcc.git
    BRANCH=lambda-p2034
    MAJOR=15
    MAJOR_MINOR=15-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'contracts-p4324'; then
    VERSION=contracts-p4324-trunk-$(date +%Y%m%d)
    URL=https://github.com/villevoutilainen/gcc.git
    BRANCH=p4324
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'p1144-trunk'; then
    VERSION=p1144-trunk-$(date +%Y%m%d)
    URL=https://github.com/Quuxplusone/gcc.git
    BRANCH=trivially-relocatable
    MAJOR=13
    MAJOR_MINOR=13-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'cxx-modules-trunk'; then
    VERSION=cxx-modules-trunk-$(date +%Y%m%d)
    URL=git://gcc.gnu.org/git/gcc.git
    BRANCH=devel/c++-modules
    MAJOR=10
    MAJOR_MINOR=10-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'cxx-coroutines-trunk'; then
    VERSION=cxx-coroutines-trunk-$(date +%Y%m%d)
    URL=https://github.com/iains/gcc-cxx-coroutines
    BRANCH=c++-coroutines
    MAJOR=15
    MAJOR_MINOR=15-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'static-analysis-trunk'; then
    VERSION=static-analysis-trunk-$(date +%Y%m%d)
    URL=git://gcc.gnu.org/git/gcc.git
    BRANCH=devel/analyzer
    MAJOR=10
    MAJOR_MINOR=10-trunk
    LANGUAGES=c,c++
    PLUGINS=analyzer
elif echo "${VERSION}" | grep 'algol68-master'; then
    VERSION=ga68-master-$(date +%Y%m%d)
    URL=https://forge.sourceware.org/jemarch/a68-gcc.git
    BRANCH=a68
    MAJOR=15
    MAJOR_MINOR=15-trunk
    # Only algol68, this is intentional.
    LANGUAGES=algol68
elif echo "${VERSION}" | grep 'gccrs-master'; then
    VERSION=gccrs-master-$(date +%Y%m%d)
    URL=https://github.com/Rust-GCC/gccrs.git
    BRANCH=master
    MAJOR=13
    MAJOR_MINOR=13-trunk
    # Only rust, this is intentional.
    LANGUAGES=rust
    # This is needed because we are using some unstable features only available from
    # nightly compiler... or using the RUSTC_BOOTSTRAP escape hatch.
    export RUSTC_BOOTSTRAP=1
elif echo "${VERSION}" | grep 'contracts-base-trunk'; then
    VERSION=contracts-base-trunk-$(date +%Y%m%d)
    URL=https://github.com/iains/gcc-git.git
    BRANCH="C++26-contracts-base"
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES=c++
elif echo "${VERSION}" | grep 'contracts-GNUext-trunk'; then
    VERSION=contracts-GNUext-trunk-$(date +%Y%m%d)
    URL=https://github.com/iains/gcc-git.git
    BRANCH="C++26-contracts-GNU-extensions"
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES=c++
elif echo "${VERSION}" | grep 'trivial-relocation-trunk'; then
    VERSION=trivial-relocation-trunk-$(date +%Y%m%d)
    URL=https://github.com/iains/gcc-git.git
    BRANCH="C++2z-trivial-relocation"
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES=c++
elif echo "${VERSION}" | grep 'notadragon-contracts-p3850'; then
    VERSION=notadragon-contracts-p3850-$(date +%Y%m%d)
    URL=https://github.com/notadragon/gnu_gcc.git
    BRANCH=contracts-p3850
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'thomas-healy-trunk'; then
    VERSION=thomas-healy-trunk-$(date +%Y%m%d)
    URL=https://github.com/healytpk/gcc-thomas-healy.git
    BRANCH=trunk
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'ilazaric-enclosing_cast'; then
    VERSION=ilazaric-enclosing_cast-$(date +%Y%m%d)
    URL=https://github.com/ilazaric/gcc.git
    BRANCH=enclosing_cast
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'expr-reflect-trunk'; then
    VERSION=expr-reflect-trunk-$(date +%Y%m%d)
    URL=https://github.com/CppReflectionAD/gcc.git
    BRANCH=p4395
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'p0917-trunk'; then
    VERSION=p0917-trunk-$(date +%Y%m%d)
    URL=https://github.com/mattkretz/gcc.git
    BRANCH=P0917_overloadable_conditional_operator
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'p4307-p4345-trunk'; then
    VERSION=p4307-p4345-trunk-$(date +%Y%m%d)
    URL=https://github.com/steve-downey/gcc.git
    BRANCH=backticks-and-uniops
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'dascandy-subsets-trunk'; then
    VERSION=dascandy-subsets-trunk-$(date +%Y%m%d)
    URL=https://github.com/dascandy/gcc.git
    BRANCH=subsets-restructured
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'dascandy-p3267-trunk'; then
    VERSION=dascandy-p3267-trunk-$(date +%Y%m%d)
    URL=https://github.com/dascandy/gcc.git
    BRANCH=contracts-postcheck-entry
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'diagnostic-annotations-trunk'; then
    VERSION=diagnostic-annotations-trunk-$(date +%Y%m%d)
    URL=https://github.com/mpusz/gcc.git
    BRANCH=feature/diagnostic-annotations
    MAJOR=17
    MAJOR_MINOR=17-trunk
    LANGUAGES=c,c++
elif echo "${VERSION}" | grep 'trunk'; then
    URL=git://gcc.gnu.org/git/gcc.git
    BRANCH=master
    MAJOR=16
    MAJOR_MINOR=16-trunk
    LANGUAGES="${LANGUAGES},go,d,rust,m2,cobol,algol68"
    VERSION=trunk-$(date +%Y%m%d)
elif echo "${VERSION}" | grep 'renovated'; then
    SUB_VERSION=$(echo "${VERSION}" | cut -d'-' -f2)
    URL="https://github.com/jwakely/gcc"
    BRANCH="renovated/gcc-${SUB_VERSION}"
    MAJOR=$(echo "${SUB_VERSION}" | cut -d'.' -f1)
    MAJOR_MINOR=renovated-$(echo "${SUB_VERSION}" | cut -d'.' -f1-2)
    INSTALL_TARGET=install
    LANGUAGES="objc,c,c++"

    # we need to bootstrap, as recent compiler will choke on some C++ code.
    BOOTSTRAP_CONFIG=" "

    if [[ "${MAJOR}" -le 4 ]]; then
        WITH_ABI=" "
        MULTILIB_ENABLED=" --disable-multilib"
    fi

    MAJOR="renovated-${MAJOR}"
else
    MAJOR=$(echo "${VERSION}" | grep -oE '^[0-9]+')
    MAJOR_MINOR=$(echo "${VERSION}" | grep -oE '^[0-9]+\.[0-9]+')
    MINOR=$(echo "${MAJOR_MINOR}" | cut -d. -f2)
    URL=git://gcc.gnu.org/git/gcc.git
    BRANCH=releases/gcc-${VERSION}
    if [[ "${MAJOR}" -gt 4 ]] || [[ "${MAJOR}" -eq 4 && "${MINOR}" -ge 7 ]]; then LANGUAGES=${LANGUAGES},go; fi
    if [[ "${MAJOR}" -ge 9 ]]; then LANGUAGES=${LANGUAGES},d; fi

    # Need this explicit flag for enabling <stacktrace> support in GCC 12 and 13.
    # See https://github.com/compiler-explorer/compiler-explorer/issues/6103
    if [[ "${MAJOR}" -eq 12 ]] || [[ "${MAJOR}" -eq 13 ]]; then CONFIG+=" --enable-libstdcxx-backtrace=yes"; fi

    # Languages introduced in 13
    if [[ "${MAJOR}" -ge 13 ]]; then LANGUAGES=${LANGUAGES},m2; fi

    # Languages introduced in 14
    if [[ "${MAJOR}" -ge 14 ]]; then LANGUAGES=${LANGUAGES},rust; fi

    # Languages introduced in 15
    if [[ "${MAJOR}" -ge 15 ]]; then LANGUAGES=${LANGUAGES},cobol; fi

    # Languages introduced in 16
    if [[ "${MAJOR}" -ge 16 ]]; then LANGUAGES=${LANGUAGES},algol68; fi

fi

## If version is prefixed by "assertions-", do the extra steps we want for the
## assertions- builds.
if [[ "${ORIG_VERSION}" == assertions-* ]]; then
    VERSION="assertions-${VERSION}"
    CONFIG+=" --enable-checking=yes,rtl,extra"
fi

FULLNAME=gcc-${VERSION}
OUTPUT=${ROOT}/${FULLNAME}.tar.xz
S3OUTPUT=""
if echo "$2" | grep s3://; then
    S3OUTPUT=$2
else
    if [[ -d "${2}" ]]; then
        OUTPUT=$2/${FULLNAME}.tar.xz
    else
        OUTPUT=${2-$OUTPUT}
    fi
fi

BINUTILS_NEEDS_GMP=
if [[ "${BINUTILS_VERSION}" == "trunk" ]]; then
    BINUTILS_REVISION="$(git ls-remote --heads ${BINUTILS_GITURL} refs/heads/master | cut -f 1)"
    BINUTILS_NEEDS_GMP=yes
fi

GCC_REVISION=$(git ls-remote --heads ${URL} "refs/heads/${BRANCH}" | cut -f 1)
REVISION="gcc-${GCC_REVISION}-binutils-${BINUTILS_REVISION}"
LAST_REVISION="${3}"

PKGVERSION="Compiler-Explorer-Build-${REVISION}"

echo "ce-build-revision:${REVISION}"
echo "ce-build-output:${OUTPUT}"

if [[ "${REVISION}" == "${LAST_REVISION}" ]]; then
    echo "ce-build-status:SKIPPED"
    exit
fi

# Workaround for Ubuntu builds
export LIBRARY_PATH=/usr/lib/x86_64-linux-gnu
STAGING_DIR=$(pwd)/staging
rm -rf "${STAGING_DIR}"
mkdir -p "${STAGING_DIR}"

rm -rf "gcc-${VERSION}"
git clone -q --depth 1 --single-branch -b "${BRANCH}" "${URL}" "gcc-${VERSION}"

echo "Downloading prerequisites"
pushd "gcc-${VERSION}"
if [[ -f ./contrib/download_prerequisites ]]; then
    # GCC 6 and older fetch the prerequisites over FTP, which networks often
    # block; the same files are served over HTTPS.
    sed -i 's|ftp://gcc.gnu.org/|https://gcc.gnu.org/|g' ./contrib/download_prerequisites
    ./contrib/download_prerequisites
else
    # Older GCCs lacked it, so this is one stolen from GCC 4.6.1
    ../download_prerequisites
fi
popd

applyPatchesAndConfig() {
    local PATCH_DIR=${ROOT}/patches/$1
    local PATCH=""
    if [[ -d ${PATCH_DIR} ]]; then
        echo "Applying patches from ${PATCH_DIR}"
        pushd "gcc-${VERSION}"
        for PATCH in "${PATCH_DIR}"/*; do
            patch -p1 <"${PATCH}"
        done
        popd
    fi

    local CONFIG_DIR=${ROOT}/config/$1
    local CONFIG_FILE=""
    if [[ -d ${CONFIG_DIR} ]]; then
        echo "Applying config from ${CONFIG_DIR}"
        for CONFIG_FILE in "${CONFIG_DIR}"/*; do
            # shellcheck disable=SC1090
            . "${CONFIG_FILE}"
        done
    fi
}

CONFIG+=" --build=x86_64-linux-gnu"
CONFIG+=" --host=x86_64-linux-gnu"
CONFIG+=" --target=x86_64-linux-gnu"
CONFIG+=" ${BOOTSTRAP_CONFIG}"
CONFIG+=" --enable-multiarch"
CONFIG+=" ${WITH_ABI}"
CONFIG+=" --with-multilib-list=m32,m64,mx32"
CONFIG+=" ${MULTILIB_ENABLED}"
CONFIG+=" --enable-clocale=gnu"
CONFIG+=" --enable-languages=${LANGUAGES}"
CONFIG+=" --enable-ld=yes"
CONFIG+=" --enable-gold=yes"
CONFIG+=" --enable-libstdcxx-time=yes"
CONFIG+=" --enable-linker-build-id"
CONFIG+=" --enable-lto"
CONFIG+=" --enable-plugins"
CONFIG+=" --enable-threads=posix"
CONFIG+=" --with-pkgversion=\"${PKGVERSION}\""
# The static analyzer branch adds a --enable-plugins configuration option
if [[ -n "${PLUGINS}" ]]; then
    CONFIG+=" --enable-plugins=${PLUGINS}"
fi

applyPatchesAndConfig "gcc${MAJOR}"
applyPatchesAndConfig "gcc${MAJOR_MINOR}"
applyPatchesAndConfig "gcc${PATCH_VERSION:-$VERSION}"

echo "Will configure with ${CONFIG}"

if [[ -z "${BINUTILS_VERSION}" ]]; then
    echo "Using host binutils $(ld -v)"
else
    BINUTILS_DIR=binutils-${BINUTILS_VERSION}
    rm -rf ${BINUTILS_DIR}

    if [[ "${BINUTILS_VERSION}" == "trunk" ]]; then
        git clone --depth=1 ${BINUTILS_GITURL} ${BINUTILS_DIR}
    else
        echo "Fetching binutils ${BINUTILS_VERSION}"
        if [[ ! -e binutils-${BINUTILS_VERSION}.tar.bz2 ]]; then
            curl -L -O https://sourceware.org/pub/binutils/releases/binutils-${BINUTILS_VERSION}.tar.bz2
        fi
        tar jxf binutils-${BINUTILS_VERSION}.tar.bz2
    fi
    mkdir ${BINUTILS_DIR}/objdir
    pushd ${BINUTILS_DIR}/objdir

    EXTRA_CONFIG_ARGS=
    GMP_DIR=../../gcc-${VERSION}/gmp
    if [[ -n "${BINUTILS_NEEDS_GMP}" ]]; then
        echo "Building GMP for binutils"
        pushd "${GMP_DIR}"
        # shellcheck disable=SC2086
        ./configure --prefix="${STAGING_DIR}" ${CONFIG}
        make -j"$(nproc)" install
        make distclean
        popd
        EXTRA_CONFIG_ARGS=--with-gmp="${STAGING_DIR}"
    fi

    # shellcheck disable=SC2086
    ../configure --prefix="${STAGING_DIR}" ${CONFIG} ${EXTRA_CONFIG_ARGS}
    make "-j$(nproc)"
    make ${INSTALL_TARGET}
    popd
fi

mkdir -p objdir
pushd objdir
# shellcheck disable=SC2086
"../gcc-${VERSION}/configure" --prefix="${STAGING_DIR}" ${CONFIG}
make "-j$(nproc)"
make ${INSTALL_TARGET}
popd

export XZ_DEFAULTS="-T 0"
tar Jcf "${OUTPUT}" --transform "s,^./,./gcc-${VERSION}/," -C "${STAGING_DIR}" .

if [[ -n "${S3OUTPUT}" ]]; then
    aws s3 cp "${OUTPUT}" "${S3OUTPUT}"
fi

echo "ce-build-status:OK"
