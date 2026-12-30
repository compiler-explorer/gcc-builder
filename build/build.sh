#!/bin/bash

set -ex

# shellcheck source=build/common.sh
. "$(dirname "${BASH_SOURCE[0]}")/common.sh"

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
BINUTILS_VERSION=2.47
BINUTILS_REVISION=$BINUTILS_VERSION
CONFIG=""

# Defaults used for nearly every builds for recent GCC.
BOOTSTRAP_CONFIG="--disable-bootstrap"
INSTALL_TARGET=install-strip
MULTILIB_ENABLED="--enable-multilib"
WITH_ABI="--with-abi=m64"
# The compilers that keep the line numbers for GCC's own backtraces, which make crash reports more useful.
COMPILERS_WITH_LINE_NUMBERS=

ORIG_VERSION="${VERSION}"
VERSION=${VERSION#"assertions-"}

# Builds the head of a branch, so the date goes in the name. $1 = repository, $2 = branch, $3 = languages.
buildBranch() {
    VERSION+=-$(date +%Y%m%d)
    URL=$1
    BRANCH=$2
    LANGUAGES=${3:-c,c++}
    COMPILERS_WITH_LINE_NUMBERS="cc1 cc1plus crab1 a681"
}

case "${VERSION}" in
trunk)
    buildBranch git://gcc.gnu.org/git/gcc.git master "${LANGUAGES},go,d,rust,m2,cobol,algol68"
    ;;
main-event-trunk)
    buildBranch https://github.com/chardan/gcc-main-event.git the-main-event
    MULTILIB_ENABLED="--disable-multilib"
    ;;
embed-trunk)
    buildBranch https://github.com/ThePhD/gcc.git feature/embed
    ;;
thephd.dev)
    buildBranch https://github.com/ThePhD/gcc.git thephd.dev
    ;;
lock3-contracts-trunk)
    buildBranch https://github.com/lock3/gcc.git contracts
    ;;
lock3-contract-labels-trunk)
    buildBranch https://github.com/lock3/gcc.git contract-labels
    ;;
contracts-nonattr | contracts-nonattr-trunk)
    VERSION=contracts-nonattr-trunk
    buildBranch https://github.com/villevoutilainen/gcc.git contracts-nonattr
    ;;
lambda-p2034 | lambda-p2034-trunk | contracts-lambda-p2034-trunk)
    VERSION=lambda-p2034-trunk
    buildBranch https://github.com/villevoutilainen/gcc.git lambda-p2034
    ;;
contracts-p4324 | contracts-p4324-trunk)
    VERSION=contracts-p4324-trunk
    buildBranch https://github.com/villevoutilainen/gcc.git p4324
    ;;
p1144-trunk)
    buildBranch https://github.com/Quuxplusone/gcc.git trivially-relocatable
    ;;
cxx-modules-trunk)
    buildBranch git://gcc.gnu.org/git/gcc.git devel/c++-modules
    ;;
cxx-coroutines-trunk)
    buildBranch https://github.com/iains/gcc-cxx-coroutines c++-coroutines
    ;;
static-analysis-trunk)
    buildBranch git://gcc.gnu.org/git/gcc.git devel/analyzer
    PLUGINS=analyzer
    ;;
algol68-master)
    VERSION=ga68-master
    # Only algol68, this is intentional.
    buildBranch https://forge.sourceware.org/jemarch/a68-gcc.git a68 algol68
    ;;
gccrs-master)
    # Only rust, this is intentional.
    buildBranch https://github.com/Rust-GCC/gccrs.git master rust
    # This is needed because we are using some unstable features only available from
    # nightly compiler... or using the RUSTC_BOOTSTRAP escape hatch.
    export RUSTC_BOOTSTRAP=1
    ;;
contracts-base-trunk)
    buildBranch https://github.com/iains/gcc-git.git C++26-contracts-base c++
    ;;
contracts-GNUext-trunk)
    buildBranch https://github.com/iains/gcc-git.git C++26-contracts-GNU-extensions c++
    ;;
trivial-relocation-trunk)
    buildBranch https://github.com/iains/gcc-git.git C++2z-trivial-relocation c++
    ;;
notadragon-contracts-p3850)
    buildBranch https://github.com/notadragon/gnu_gcc.git contracts-p3850
    ;;
thomas-healy-trunk)
    buildBranch https://github.com/healytpk/gcc-thomas-healy.git trunk
    ;;
ilazaric-enclosing_cast)
    buildBranch https://github.com/ilazaric/gcc.git enclosing_cast
    ;;
expr-reflect-trunk)
    buildBranch https://github.com/CppReflectionAD/gcc.git p4395
    ;;
p0917-trunk)
    buildBranch https://github.com/mattkretz/gcc.git P0917_overloadable_conditional_operator
    ;;
p4307-p4345-trunk)
    buildBranch https://github.com/steve-downey/gcc.git backticks-and-uniops
    ;;
dascandy-subsets-trunk)
    buildBranch https://github.com/dascandy/gcc.git subsets-restructured
    ;;
dascandy-p3267-trunk)
    buildBranch https://github.com/dascandy/gcc.git contracts-postcheck-entry
    ;;
diagnostic-annotations-trunk)
    buildBranch https://github.com/mpusz/gcc.git feature/diagnostic-annotations
    ;;
renovated-*)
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
    ;;
*)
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

    # GCC 14 is the oldest version that still gets new releases
    if [[ "${MAJOR}" -ge 14 ]]; then COMPILERS_WITH_LINE_NUMBERS="cc1 cc1plus"; fi

    # Languages introduced in 15
    if [[ "${MAJOR}" -ge 15 ]]; then LANGUAGES=${LANGUAGES},cobol; fi

    # Languages introduced in 16
    if [[ "${MAJOR}" -ge 16 ]]; then LANGUAGES=${LANGUAGES},algol68; fi
    ;;
esac

## If version is prefixed by "assertions-", do the extra steps we want for the
## assertions- builds.
if [[ "${ORIG_VERSION}" == assertions-* ]]; then
    VERSION="assertions-${VERSION}"
    CONFIG+=" --enable-checking=yes,rtl,extra"
fi

FULLNAME=gcc-${VERSION}
setOutput "$2"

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

# Only release and renovated builds set MAJOR and MAJOR_MINOR
applyPatchesAndConfig "gcc${MAJOR}" "${FULLNAME}"
applyPatchesAndConfig "gcc${MAJOR_MINOR}" "${FULLNAME}"
applyPatchesAndConfig "gcc${VERSION}" "${FULLNAME}"

echo "Will configure with ${CONFIG}"

if [[ -z "${BINUTILS_VERSION}" ]]; then
    echo "Using host binutils $(ld -v)"
else
    BINUTILS_DIR=binutils-${BINUTILS_VERSION}
    rm -rf ${BINUTILS_DIR}

    echo "Fetching binutils ${BINUTILS_VERSION}"
    if [[ ! -e ${BINUTILS_DIR}.tar.bz2 ]]; then
        curl -L -O https://sourceware.org/pub/binutils/releases/${BINUTILS_DIR}.tar.bz2
    fi
    tar jxf ${BINUTILS_DIR}.tar.bz2
    mkdir ${BINUTILS_DIR}/objdir
    pushd ${BINUTILS_DIR}/objdir

    # shellcheck disable=SC2086
    ../configure --prefix="${STAGING_DIR}" ${CONFIG}
    make "-j$(nproc)"
    make ${INSTALL_TARGET}
    popd
fi

COMPILER_FLAGS=()
if [[ -n "${COMPILERS_WITH_LINE_NUMBERS}" ]]; then
    # Full debug information (-g) is about six times the size of -g1, which has all that a backtrace needs. The
    # libraries that GCC builds for users' programs keep their usual flags.
    COMPILER_FLAGS=(CFLAGS="-g1 -O2" CXXFLAGS="-g1 -O2" CFLAGS_FOR_TARGET="-g -O2" CXXFLAGS_FOR_TARGET="-g -O2")
fi

mkdir -p objdir
pushd objdir
# shellcheck disable=SC2086
"../gcc-${VERSION}/configure" --prefix="${STAGING_DIR}" ${CONFIG} "${COMPILER_FLAGS[@]}"
make "-j$(nproc)"
make ${INSTALL_TARGET}
if [[ -n "${COMPILERS_WITH_LINE_NUMBERS}" ]]; then
    # install-strip has just removed the line numbers, so copy the unstripped compilers over the installed ones. Each adds
    # about 90MB to the install, so the other languages stay stripped.
    for COMPILER in ${COMPILERS_WITH_LINE_NUMBERS}; do
        # Most branches build only some of the languages.
        if [[ -f gcc/${COMPILER} ]]; then
            cp "gcc/${COMPILER}" "$("${STAGING_DIR}/bin/gcc" -print-prog-name=${COMPILER})"
        fi
    done
fi
popd

packageOutput
