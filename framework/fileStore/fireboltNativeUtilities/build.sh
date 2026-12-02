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
# build.sh — single entry point for the firebolt-native live API tests.
#
# Running ./build.sh will, by itself:
#   1. (optionally) cross-build GoogleTest into the sysroot if requested
#   2. generate the skeleton libFireboltClient and link the test against it
#      (via build-skeleton.sh)
#   3. produce the deployable binary: build/firebolt-native
#
# You do NOT need the real FireboltClient lib at build time — only its public
# headers. The device's real libFireboltClient.so (same SONAME) supplies the
# implementation at runtime. See build-skeleton.sh for the full rationale.
#
# Usage:
#   ./build.sh                   # auto-detect deps, build only what's missing
#   ./build.sh --clean           # wipe build dir first, then build
#   ./build.sh --with-gtest      # force-rebuild GoogleTest even if present
#   ./build.sh --with-firebolt   # force-refetch Firebolt headers even if present
#   ./build.sh --deps            # force both (= --with-gtest --with-firebolt)
#   ./build.sh --clean --deps
#   ./build.sh --no-sync         # skip fetching src/ and include/ from tdk-video
#   ./build.sh --host 192.168.162.222  # build, then copy binary to root@host:/opt/
#
# Before building, tdk-video is cloned into tdk-video/ next to this script, and
# Firebolt_Native/src and Firebolt_Native/include from it are copied next to
# this script.
# Env overrides: TDK_VIDEO_REPO (default https://github.com/rdkcentral/tdk-video.git),
# TDK_VIDEO_REF (branch/tag, default: the branch this tdk-core checkout is on,
# falling back to the repo's default branch if it does not exist there).
#
# By default dependencies are AUTO-DETECTED in $SDKTARGETSYSROOT: GoogleTest is
# built only if libgtest is missing, and the Firebolt headers are fetched only
# if firebolt/firebolt.h is missing. The --with-* / --deps flags force a
# (re)build of that dependency regardless of what is already installed.
#
# Prereqs:
#   - RDK9 environment sourced (for a cross build):
#       source ~/abhi/RDK9_SDK/environment-setup-armv7vet2hf-neon-rdk-linux-gnueabi
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

CLEAN=""
FORCE_GTEST=false
FORCE_FIREBOLT=false
HOST=""
SYNC_SOURCES=true
while (($#)); do
    arg="$1"
    case "${arg}" in
        --clean)        CLEAN="--clean" ;;
        --with-gtest)   FORCE_GTEST=true ;;
        --with-firebolt) FORCE_FIREBOLT=true ;;
        --deps)         FORCE_GTEST=true; FORCE_FIREBOLT=true ;;
        --no-sync)      SYNC_SOURCES=false ;;
        --host)
            if (($# < 2)) || [[ -z "$2" || "$2" == -* ]]; then
                echo "ERROR: --host requires a device hostname or IP." >&2
                exit 2
            fi
            HOST="$2"
            shift
            ;;
        --host=*)
            HOST="${arg#--host=}"
            if [[ -z "${HOST}" ]]; then
                echo "ERROR: --host requires a device hostname or IP." >&2
                exit 2
            fi
            ;;
        --help|-h)
            sed -n '2,30p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
            exit 0
            ;;
        *)
            echo "Unknown option: ${arg}" >&2
            exit 2
            ;;
    esac
    shift
done

SYSROOT="${SDKTARGETSYSROOT:-}"

# ---------------------------------------------------------------------------
# 0. Sources: clone tdk-video and copy Firebolt_Native/{src,include} next to
#    these scripts, where build-skeleton.sh expects them.
# ---------------------------------------------------------------------------
sync_sources() {
    local repo="${TDK_VIDEO_REPO:-https://github.com/rdkcentral/tdk-video.git}"
    local ref="${TDK_VIDEO_REF:-}"
    local clone_dir="${SCRIPT_DIR}/tdk-video"
    # Default to the branch this tdk-core checkout is on (empty if detached or
    # not a git checkout, which means the repo's default branch).
    if [[ -z "${ref}" ]]; then
        ref="$(git -C "${SCRIPT_DIR}" rev-parse --abbrev-ref HEAD 2>/dev/null || true)"
        [[ "${ref}" == "HEAD" ]] && ref=""
    fi
    # The sourced RDK env points the CA variables at sysroot paths that do not
    # exist on the host, so run git without them.
    local -a gitenv=(env -u SSL_CERT_FILE -u CURL_CA_BUNDLE -u OPENSSL_CONF -u SSL_CERT_DIR)
    local ca
    for ca in /etc/ssl/certs/ca-certificates.crt /etc/pki/tls/certs/ca-bundle.crt \
              /etc/ssl/ca-bundle.pem /etc/ssl/cert.pem; do
        if [[ -f "${ca}" ]]; then gitenv+=("GIT_SSL_CAINFO=${ca}"); break; fi
    done

    echo "==> Fetching Firebolt_Native sources from ${repo} (${ref:-default branch})"
    rm -rf "${clone_dir}"
    if [[ -n "${ref}" ]] && "${gitenv[@]}" git clone --depth 1 --branch "${ref}" "${repo}" "${clone_dir}"; then
        :
    else
        if [[ -n "${ref}" ]]; then
            echo "    branch '${ref}' not found in ${repo}; using its default branch"
        fi
        rm -rf "${clone_dir}"
        "${gitenv[@]}" git clone --depth 1 "${repo}" "${clone_dir}"
    fi

    local native="${clone_dir}/Firebolt_Native"
    if [[ ! -d "${native}/src" || ! -d "${native}/include" ]]; then
        echo "ERROR: Firebolt_Native/{src,include} not found in ${repo}." >&2
        exit 1
    fi

    rm -rf "${SCRIPT_DIR}/src" "${SCRIPT_DIR}/include"
    cp -a "${native}/src" "${SCRIPT_DIR}/src"
    cp -a "${native}/include" "${SCRIPT_DIR}/include"
    echo "    copied src/ and include/ from tdk-video/Firebolt_Native"
}

if [[ "${SYNC_SOURCES}" == true ]]; then
    sync_sources
fi

# ---------------------------------------------------------------------------
# Dependency detection helpers. Look in the sysroot the toolchain actually
# searches ($SDKTARGETSYSROOT/usr/{lib,include}).
# ---------------------------------------------------------------------------
gtest_installed() {
    [[ -n "${SYSROOT}" ]] || return 1
    # libgtest.a (static, what we install) or libgtest.so, plus the header.
    { compgen -G "${SYSROOT}/usr/lib/libgtest.*" >/dev/null \
      || compgen -G "${SYSROOT}/usr/lib64/libgtest.*" >/dev/null; } \
      && [[ -f "${SYSROOT}/usr/include/gtest/gtest.h" ]]
}

firebolt_headers_installed() {
    [[ -n "${SYSROOT}" ]] || return 1
    [[ -f "${SYSROOT}/usr/include/firebolt/firebolt.h" \
       && -f "${SYSROOT}/usr/include/firebolt/config.h" ]]
}

# ---------------------------------------------------------------------------
# 1. GoogleTest: build if forced or not already present in the sysroot.
# ---------------------------------------------------------------------------
if [[ "${FORCE_GTEST}" == true ]]; then
    echo "==> Building GoogleTest (forced via --with-gtest)"
    "${SCRIPT_DIR}/build-gtest.sh" ${CLEAN}
elif gtest_installed; then
    :
else
    echo "==> GoogleTest not found in sysroot — building (build-gtest.sh)"
    "${SCRIPT_DIR}/build-gtest.sh" ${CLEAN}
fi

# ---------------------------------------------------------------------------
# 2. Firebolt headers: fetch if forced or not already present in the sysroot.
# ---------------------------------------------------------------------------
if [[ "${FORCE_FIREBOLT}" == true ]]; then
    echo "==> Fetching Firebolt headers (forced via --with-firebolt)"
    "${SCRIPT_DIR}/build-firebolt-headers.sh" ${CLEAN}
elif firebolt_headers_installed; then
    :
else
    echo "==> Firebolt headers not found in sysroot — fetching (build-firebolt-headers.sh)"
    "${SCRIPT_DIR}/build-firebolt-headers.sh" ${CLEAN}
fi

# ---------------------------------------------------------------------------
# 3+4. Generate the skeleton lib and build/link the test binary.
# ---------------------------------------------------------------------------
"${SCRIPT_DIR}/build-skeleton.sh" ${CLEAN}

if [[ -n "${HOST}" ]]; then
    BIN="${SCRIPT_DIR}/build/firebolt-native"
    if [[ ! -f "${BIN}" ]]; then
        echo "ERROR: build succeeded but expected binary is missing: ${BIN}" >&2
        exit 1
    fi
    if ! command -v scp >/dev/null 2>&1; then
        echo "ERROR: scp is required to deploy the binary to ${HOST}." >&2
        exit 1
    fi
    echo "==> Copying ${BIN} to root@${HOST}:/opt/"
    scp -O "${BIN}" "root@${HOST}:/opt/"
    echo "Deployed: root@${HOST}:/opt/firebolt-native"
fi
