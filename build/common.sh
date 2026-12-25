#!/bin/bash

# Shared by the build scripts, which all take the version, where to put the result, and set ROOT, FULLNAME and
# STAGING_DIR for these functions to use.

# Sets OUTPUT, the archive to create, and S3OUTPUT, where to upload it if that was asked for.
# $1 = where to put the result: a directory, a file, or an s3:// URL. The default is a file in ROOT.
setOutput() {
    OUTPUT=${ROOT}/${FULLNAME}.tar.xz
    S3OUTPUT=""
    if [[ "$1" == *s3://* ]]; then
        S3OUTPUT=$1
    elif [[ -d "$1" ]]; then
        OUTPUT=$1/${FULLNAME}.tar.xz
    elif [[ -n "$1" ]]; then
        OUTPUT=$1
    fi
}

# Archives the installed compiler in STAGING_DIR, and uploads it if that was asked for.
packageOutput() {
    export XZ_DEFAULTS="-T 0"
    tar Jcf "${OUTPUT}" --transform "s,^./,./${FULLNAME}/," -C "${STAGING_DIR}" .

    if [[ -n "${S3OUTPUT}" ]]; then
        aws s3 cp "${OUTPUT}" "${S3OUTPUT}"
    fi

    echo "ce-build-status:OK"
}

# Applies patches/$1 to the source in $2, and sources the files in config/$1, if there are any.
applyPatchesAndConfig() {
    local PATCH_DIR=${ROOT}/patches/$1
    local PATCH=""
    if [[ -d ${PATCH_DIR} ]]; then
        echo "Applying patches from ${PATCH_DIR}"
        pushd "$2"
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
