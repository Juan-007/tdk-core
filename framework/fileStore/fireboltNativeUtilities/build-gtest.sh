#!/usr/bin/env bash
##########################################################################
# If not stated otherwise in this file or this component's Licenses.txt
# file the following copyright and licenses apply:
#
# Copyright 2026 RDK Management
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
# http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
##########################################################################
# =============================================================================
# build-gtest.sh — cross-build GoogleTest and install it into the sysroot.
#
# Builds GoogleTest release-1.11.0 with the sourced RDK9 cross toolchain and
# installs the libs/headers into $SDKTARGETSYSROOT/usr so that -lgtest (and
# find_package(GTest)) resolve for the device_uid_gtest build.
#
# Usage:
#   ./build-gtest.sh            # fetch + cross-build + install into sysroot
#   ./build-gtest.sh --clean    # wipe the gtest build dir first
#
# Env overrides:
#   GTEST_VERSION   GoogleTest version to build (default: 1.11.0)
#   INSTALL_PREFIX  install destination (default: $SDKTARGETSYSROOT/usr)
#   GTEST_TARBALL   path to a pre-downloaded release-X.Y.Z.tar.gz (offline use;
#                   skips the network download entirely)
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${SCRIPT_DIR}/.gtest"
GTEST_VERSION="${GTEST_VERSION:-1.11.0}"

if [[ "${1:-}" == "--clean" ]]; then
    rm -rf "${WORK_DIR}"
fi

if [[ -z "${SDKTARGETSYSROOT:-}" ]]; then
    echo "ERROR: SDKTARGETSYSROOT is not set. Source the RDK9 environment-setup first." >&2
    exit 1
fi

INSTALL_PREFIX="${INSTALL_PREFIX:-${SDKTARGETSYSROOT}/usr}"

# release-1.11.0 uses the old "release-X.Y.Z" tag scheme (GoogleTest switched to
# "vX.Y.Z" from 1.13.0 onward). The source dir inside the archive is named
# googletest-release-X.Y.Z.
GTEST_TAG="release-${GTEST_VERSION}"
SRC_DIR="${WORK_DIR}/googletest-${GTEST_TAG}"
TARBALL="${WORK_DIR}/gtest-${GTEST_VERSION}.tar.gz"
BUILD_DIR="${WORK_DIR}/build"
ARCHIVE_URL="https://github.com/google/googletest/archive/refs/tags/${GTEST_TAG}.tar.gz"

mkdir -p "${WORK_DIR}"

# ---------------------------------------------------------------------------
# Fetch sources (skip if already present).
# ---------------------------------------------------------------------------
# Resolve the host CA bundle. Sourcing the RDK9 environment-setup points
# SSL_CERT_FILE / CURL_CA_BUNDLE / OPENSSL_CONF at paths *inside* the SDK
# sysroot (e.g. .../x86_64-oesdk-linux/usr/lib/ssl-3/certs/ca-certificates.crt)
# which do not exist on the host, so curl fails with:
#   curl: (77) error setting certificate file: .../ca-certificates.crt
# Clear those cross-paths and point curl at the host's real CA store.
find_host_ca() {
    local c
    for c in /etc/ssl/certs/ca-certificates.crt \
             /etc/pki/tls/certs/ca-bundle.crt \
             /etc/ssl/ca-bundle.pem \
             /etc/ssl/cert.pem; do
        [[ -f "$c" ]] && { echo "$c"; return 0; }
    done
    return 1
}

if [[ ! -d "${SRC_DIR}" ]]; then
    if [[ -n "${GTEST_TARBALL:-}" ]]; then
        echo "[gtest] Using local tarball ${GTEST_TARBALL}"
        tar -xzf "${GTEST_TARBALL}" -C "${WORK_DIR}"
    else
        echo "[gtest] Downloading GoogleTest ${GTEST_TAG}"
        CURL_OPTS=()
        if HOST_CA="$(find_host_ca)"; then
            CURL_OPTS+=(--cacert "${HOST_CA}")
        else
            echo "[gtest] WARNING: no host CA bundle found; trying without verification" >&2
            CURL_OPTS+=(--insecure)
        fi
        # Drop the SDK's cross CA/openssl env so curl uses the host store.
        env -u SSL_CERT_FILE -u CURL_CA_BUNDLE -u OPENSSL_CONF -u SSL_CERT_DIR \
            curl -fsSL "${CURL_OPTS[@]}" "${ARCHIVE_URL}" -o "${TARBALL}"
        tar -xzf "${TARBALL}" -C "${WORK_DIR}"
    fi
fi

# ---------------------------------------------------------------------------
# Cross-build + install. $CXX/$CC from the sourced env carry --sysroot, so
# CMAKE_FIND_ROOT_PATH keeps discovery inside the sysroot.
# ---------------------------------------------------------------------------
echo "[gtest] Configuring (install prefix: ${INSTALL_PREFIX})"
cmake -S "${SRC_DIR}" -B "${BUILD_DIR}" \
    -DCMAKE_BUILD_TYPE=Release \
    -DBUILD_SHARED_LIBS=OFF \
    -DBUILD_GMOCK=ON \
    -DINSTALL_GTEST=ON \
    -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
    -DCMAKE_FIND_ROOT_PATH="${SDKTARGETSYSROOT}" \
    -DCMAKE_PREFIX_PATH="${SDKTARGETSYSROOT}/usr"

echo "[gtest] Building"
cmake --build "${BUILD_DIR}" --parallel

echo "[gtest] Installing into ${INSTALL_PREFIX}"
cmake --install "${BUILD_DIR}"

echo
echo "GoogleTest ${GTEST_VERSION} installed into ${INSTALL_PREFIX}"
echo "  headers: ${INSTALL_PREFIX}/include/gtest, ${INSTALL_PREFIX}/include/gmock"
echo "  libs:    ${INSTALL_PREFIX}/lib (libgtest.a, libgmock.a, ...)"
