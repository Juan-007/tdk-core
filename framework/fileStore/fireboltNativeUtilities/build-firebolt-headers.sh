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
# build-firebolt-headers.sh — fetch the Firebolt public headers and install
# them into the sysroot (no prebuilt FireboltClient lib required).
#
# The Option B skeleton build (build-skeleton.sh) only needs the PUBLIC HEADERS
# of firebolt-cpp-client + firebolt-cpp-transport at compile time — the real
# shared library is supplied on the device at runtime. This script git-clones
# both public repos and copies their include/firebolt trees into the sysroot so
# that -I$SDKTARGETSYSROOT/usr/include resolves <firebolt/firebolt.h> etc.
#
# Repos (public, rdkcentral):
#   https://github.com/rdkcentral/firebolt-cpp-client     (default branch: develop)
#   https://github.com/rdkcentral/firebolt-cpp-transport  (default branch: develop)
#
# Usage:
#   ./build-firebolt-headers.sh            # clone + install headers into sysroot
#   ./build-firebolt-headers.sh --clean    # wipe the clone cache first
#
# Env overrides:
#   INSTALL_PREFIX            install destination (default: $SDKTARGETSYSROOT/usr)
#   FIREBOLT_CPP_CLIENT       client version/branch/tag to fetch (e.g. v0.8.0)
#   FIREBOLT_CPP_TRANSPORT    transport version/branch/tag to fetch (e.g. v1.1.12)
#   FIREBOLT_CLIENT_REPO      client repo URL
#   FIREBOLT_CLIENT_REF       client branch/tag/commit (default: develop)
#   FIREBOLT_TRANSPORT_REPO   transport repo URL
#   FIREBOLT_TRANSPORT_REF    transport branch/tag/commit (default: develop)
#
# FIREBOLT_CPP_CLIENT / FIREBOLT_CPP_TRANSPORT are the convenient way to pin a
# version, e.g.:
#   export FIREBOLT_CPP_CLIENT=v0.8.0
#   ./build-firebolt-headers.sh
# (FIREBOLT_CLIENT_REF / FIREBOLT_TRANSPORT_REF still work and take precedence.)
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="${SCRIPT_DIR}/.firebolt"

CLIENT_REPO="${FIREBOLT_CLIENT_REPO:-https://github.com/rdkcentral/firebolt-cpp-client.git}"
# Ref precedence: explicit FIREBOLT_CLIENT_REF, then the friendly
# FIREBOLT_CPP_CLIENT version, else the develop branch.
CLIENT_REF="${FIREBOLT_CLIENT_REF:-${FIREBOLT_CPP_CLIENT:-develop}}"
TRANSPORT_REPO="${FIREBOLT_TRANSPORT_REPO:-https://github.com/rdkcentral/firebolt-cpp-transport.git}"
TRANSPORT_REF="${FIREBOLT_TRANSPORT_REF:-${FIREBOLT_CPP_TRANSPORT:-develop}}"

if [[ "${1:-}" == "--clean" ]]; then
    rm -rf "${WORK_DIR}"
fi

if [[ -z "${SDKTARGETSYSROOT:-}" ]]; then
    echo "ERROR: SDKTARGETSYSROOT is not set. Source the RDK9 environment-setup first." >&2
    exit 1
fi

INSTALL_PREFIX="${INSTALL_PREFIX:-${SDKTARGETSYSROOT}/usr}"
INSTALL_INC="${INSTALL_PREFIX}/include/firebolt"

mkdir -p "${WORK_DIR}"

# ---------------------------------------------------------------------------
# git clone over HTTPS can hit the same SDK-cross CA problem as curl: the
# sourced RDK env points SSL_CERT_FILE / CURL_CA_BUNDLE at sysroot paths that
# do not exist on the host. Run git with the SDK's cross CA env stripped and
# the host CA bundle restored so TLS verification succeeds.
# ---------------------------------------------------------------------------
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

HOST_CA="$(find_host_ca || true)"

host_git() {
    local -a gitenv=(env -u SSL_CERT_FILE -u CURL_CA_BUNDLE -u OPENSSL_CONF -u SSL_CERT_DIR)
    if [[ -n "${HOST_CA}" ]]; then
        gitenv+=("GIT_SSL_CAINFO=${HOST_CA}")
    fi
    "${gitenv[@]}" git "$@"
}

# ---------------------------------------------------------------------------
# Shallow-clone (or update) a repo at a given ref.
# ---------------------------------------------------------------------------
clone_repo() {
    local name="$1" repo="$2" ref="$3"
    local dest="${WORK_DIR}/${name}"
    if [[ -d "${dest}/.git" ]]; then
        echo "[firebolt] Updating ${name} (${ref})"
        host_git -C "${dest}" fetch --depth 1 origin "${ref}"
        host_git -C "${dest}" checkout -q FETCH_HEAD
    else
        echo "[firebolt] Cloning ${name} (${ref}) from ${repo}"
        host_git clone --depth 1 --branch "${ref}" "${repo}" "${dest}"
    fi
}

clone_repo "firebolt-cpp-client" "${CLIENT_REPO}" "${CLIENT_REF}"
clone_repo "firebolt-cpp-transport" "${TRANSPORT_REPO}" "${TRANSPORT_REF}"

CLIENT_SRC_INC="${WORK_DIR}/firebolt-cpp-client/include/firebolt"
TRANSPORT_SRC_INC="${WORK_DIR}/firebolt-cpp-transport/include/firebolt"

if [[ ! -f "${CLIENT_SRC_INC}/firebolt.h" ]]; then
    echo "ERROR: ${CLIENT_SRC_INC}/firebolt.h missing after clone." >&2
    exit 1
fi
if [[ ! -f "${TRANSPORT_SRC_INC}/config.h.in" ]]; then
    echo "ERROR: ${TRANSPORT_SRC_INC}/config.h.in missing after clone." >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# Install headers into the sysroot. Transport headers first, then client, so
# the client's firebolt.h and friends sit alongside the transport types.
# ---------------------------------------------------------------------------
echo "[firebolt] Installing headers into ${INSTALL_INC}"
mkdir -p "${INSTALL_INC}"
cp -a "${TRANSPORT_SRC_INC}/." "${INSTALL_INC}/"
cp -a "${CLIENT_SRC_INC}/." "${INSTALL_INC}/"

# ---------------------------------------------------------------------------
# Generate client_export.h (normally produced by CMake generate_export_header)
# and render config.h from config.h.in so the headers are usable as-is.
# ---------------------------------------------------------------------------
cat > "${INSTALL_INC}/client_export.h" <<'EOF'
#ifndef FIREBOLTCLIENT_EXPORT_H
#define FIREBOLTCLIENT_EXPORT_H

#ifdef FIREBOLTCLIENT_STATIC_DEFINE
#  define FIREBOLTCLIENT_EXPORT
#  define FIREBOLTCLIENT_NO_EXPORT
#else
#  ifndef FIREBOLTCLIENT_EXPORT
#    define FIREBOLTCLIENT_EXPORT __attribute__((visibility("default")))
#  endif
#  ifndef FIREBOLTCLIENT_NO_EXPORT
#    define FIREBOLTCLIENT_NO_EXPORT __attribute__((visibility("hidden")))
#  endif
#endif

#ifndef FIREBOLTCLIENT_DEPRECATED
#  define FIREBOLTCLIENT_DEPRECATED __attribute__ ((__deprecated__))
#endif

#ifndef FIREBOLTCLIENT_DEPRECATED_EXPORT
#  define FIREBOLTCLIENT_DEPRECATED_EXPORT FIREBOLTCLIENT_EXPORT FIREBOLTCLIENT_DEPRECATED
#endif

#ifndef FIREBOLTCLIENT_DEPRECATED_NO_EXPORT
#  define FIREBOLTCLIENT_DEPRECATED_NO_EXPORT FIREBOLTCLIENT_NO_EXPORT FIREBOLTCLIENT_DEPRECATED
#endif

#endif /* FIREBOLTCLIENT_EXPORT_H */
EOF

# config.h: only token is @FIREBOLT_LEGACY_RPC_V1@ — default to false.
sed 's/@FIREBOLT_LEGACY_RPC_V1@/false/g' \
    "${INSTALL_INC}/config.h.in" > "${INSTALL_INC}/config.h"

echo
echo "Firebolt headers installed into ${INSTALL_INC}"
echo "  client:    ${CLIENT_REF}  (${CLIENT_REPO})"
echo "  transport: ${TRANSPORT_REF}  (${TRANSPORT_REPO})"
echo "  generated: client_export.h, config.h"
