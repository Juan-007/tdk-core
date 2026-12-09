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
# build-skeleton.sh  —  Option B: ABI "skeleton" FireboltClient library.
#
# Instead of linking the real libFireboltClient at build time, this script
# GENERATES a skeleton shared library that exports only the one symbol the test
# actually needs at link time:
#
#     Firebolt::IFireboltAccessor::Instance()
#
# Every other call (Connect, DeviceInterface, uid, ...) is a *pure-virtual*
# call resolved through the object's vtable at RUNTIME, so no named symbol is
# referenced at link time. Config/Result/enums are header-only/inline.
#
# The skeleton is given the SAME SONAME as the real device library
# (libFireboltClient.so.<MAJOR>). At build time the linker is satisfied by the
# skeleton; on the DEVICE, the real libFireboltClient.so.<MAJOR> (same SONAME)
# resolves Instance() and all vtables and does the real work. The skeleton is
# NEVER deployed.
#
# IMPORTANT / honest caveats:
#   * This still needs the real PUBLIC HEADERS to compile the test (so the
#     compiler emits the correct mangled symbol + inline Config/Result code).
#     They are taken from the in-repo client + transport include trees.
#   * The SONAME must match the device's real lib EXACTLY. Verify on device:
#       readelf -d /usr/lib/libFireboltClient.so* | grep SONAME
#     and override with FIREBOLT_SONAME=... if it differs.
#   * ABI must match: this only works because Instance() is a static method
#     (name-only mangling) and everything else is vtable/inline.
#
# Usage:
#   ./build-skeleton.sh            # generate skeleton + build the test
#   ./build-skeleton.sh --clean    # wipe the build dir first
#
# Env overrides:
#   CXX              C++ compiler (default: $CXX or g++). For cross builds,
#                    source the RDK env so CXX carries --sysroot.
#   CLIENT_INC       client public include dir
#                    (default: $SDKTARGETSYSROOT/usr/include, i.e. where
#                     build-firebolt-headers.sh installs the headers)
#   TRANSPORT_INC    transport public include dir
#                    (default: $SDKTARGETSYSROOT/usr/include)
#   FIREBOLT_SONAME  override SONAME (default: libFireboltClient.so.<MAJOR>)
#   REAL_LIB         path to a real libFireboltClient.so* to read SONAME from
#                    (optional; most robust — uses the device's actual SONAME)
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
BUILD_DIR="${SCRIPT_DIR}/build"
GEN_DIR="${BUILD_DIR}/generated"

if [[ "${1:-}" == "--clean" ]]; then
    rm -rf "${BUILD_DIR}"
fi

CXX="${CXX:-g++}"
# Strip the final binary to shrink it (default on). Set STRIP_BINARY=0 to keep
# symbols (e.g. for debugging / symbolized backtraces).
STRIP_BINARY="${STRIP_BINARY:-1}"
# Default to the sysroot include dir, where build-firebolt-headers.sh installs
# the Firebolt public headers. Fall back to a sibling source checkout if present.
DEFAULT_INC=""
if [[ -n "${SDKTARGETSYSROOT:-}" ]]; then
    DEFAULT_INC="${SDKTARGETSYSROOT}/usr/include"
fi
CLIENT_INC="${CLIENT_INC:-${DEFAULT_INC:-${ROOT_DIR}/firebolt-cpp-client/include}}"
TRANSPORT_INC="${TRANSPORT_INC:-${DEFAULT_INC:-${ROOT_DIR}/firebolt-cpp-transport/include}}"
CONFIG_H_IN="${TRANSPORT_INC}/firebolt/config.h.in"

# ---------------------------------------------------------------------------
# Sanity checks
# ---------------------------------------------------------------------------
if [[ ! -f "${CLIENT_INC}/firebolt/firebolt.h" ]]; then
    echo "ERROR: client headers not found at ${CLIENT_INC}/firebolt/firebolt.h" >&2
    echo "       Run ./build-firebolt-headers.sh first (or ./build.sh --with-firebolt)," >&2
    echo "       or set CLIENT_INC to a firebolt-cpp-client/include directory." >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# Resolve SONAME
#   1) explicit FIREBOLT_SONAME, else
#   2) read from a provided REAL_LIB via readelf, else
#   3) derive major from firebolt-cpp-client/.version (fallback 0)
# ---------------------------------------------------------------------------
SONAME="${FIREBOLT_SONAME:-}"
if [[ -z "${SONAME}" && -n "${REAL_LIB:-}" && -f "${REAL_LIB}" ]]; then
    SONAME="$(readelf -d "${REAL_LIB}" 2>/dev/null \
        | sed -n 's/.*SONAME.*\[\(.*\)\].*/\1/p' | head -n1 || true)"
fi
if [[ -z "${SONAME}" ]]; then
    MAJOR="0"
    if [[ -f "${ROOT_DIR}/firebolt-cpp-client/.version" ]]; then
        VER="$(tr -d '[:space:]' < "${ROOT_DIR}/firebolt-cpp-client/.version")"
        MAJOR="${VER%%.*}"
        [[ -z "${MAJOR}" ]] && MAJOR="0"
    fi
    SONAME="libFireboltClient.so.${MAJOR}"
fi

mkdir -p "${GEN_DIR}/firebolt"

# ---------------------------------------------------------------------------
# Generate firebolt/client_export.h  (normally produced by CMake
# generate_export_header for the FireboltClient target).
# ---------------------------------------------------------------------------
cat > "${GEN_DIR}/firebolt/client_export.h" <<'EOF'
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

# ---------------------------------------------------------------------------
# Generate firebolt/config.h from the transport config.h.in. The only token
# is @FIREBOLT_LEGACY_RPC_V1@; default it to false for a skeleton build.
# If config.h.in is not present (headers already installed with a rendered
# config.h), skip — the installed firebolt/config.h is used instead.
# ---------------------------------------------------------------------------
if [[ -f "${CONFIG_H_IN}" ]]; then
    sed 's/@FIREBOLT_LEGACY_RPC_V1@/false/g' "${CONFIG_H_IN}" \
        > "${GEN_DIR}/firebolt/config.h"
elif [[ ! -f "${CLIENT_INC}/firebolt/config.h" ]]; then
    echo "ERROR: neither ${CONFIG_H_IN} nor ${CLIENT_INC}/firebolt/config.h found." >&2
    echo "       Run ./build-firebolt-headers.sh first (or ./build.sh --with-firebolt)." >&2
    exit 1
fi

# ---------------------------------------------------------------------------
# Generate the skeleton source. It defines ONLY the one static accessor symbol
# the test references at link time. Rather than hard-coding the namespace,
# class and return type, they are PARSED from the public header so the skeleton
# tracks the real API automatically.
#
#   - namespace + class are discovered by scanning firebolt.h for the enclosing
#     scope of the `static <ret>& Instance();` declaration.
#   - the return type is taken via decltype(...) on the declaration itself, so
#     the definition auto-matches even if the header's return type changes.
#
# At runtime on the device this definition is shadowed by the real library
# (same SONAME); the skeleton copy exists purely to satisfy the link.
# ---------------------------------------------------------------------------
HEADER="${CLIENT_INC}/firebolt/firebolt.h"

# Regex matching the accessor's `static ... Instance();` declaration.
INSTANCE_RE='static[[:space:]]+.*Instance[[:space:]]*\([[:space:]]*\)[[:space:]]*;'

if ! grep -Eq "${INSTANCE_RE}" "${HEADER}"; then
    echo "ERROR: could not find a 'static ... Instance();' declaration in ${HEADER}" >&2
    echo "       The accessor API may have changed; update build-skeleton.sh." >&2
    exit 1
fi

# Enclosing class/struct: the most recent class|struct seen before Instance().
# The declared name is the LAST identifier before any base-class list ':' or
# body '{'; this skips export macros/attributes such as
#   class FIREBOLTCLIENT_EXPORT IFireboltAccessor
# where the real name (IFireboltAccessor) follows the macro.
ACCESSOR_CLASS="$(awk -v re="${INSTANCE_RE}" '
    /(^|[^A-Za-z0-9_])(class|struct)[[:space:]]/ {
        line = $0
        sub(/.*(class|struct)[[:space:]]+/, "", line)  # drop up to the keyword
        sub(/[{:;].*$/, "", line)                       # drop base list / body / fwd-decl
        gsub(/[[:space:]]+$/, "", line)                 # trailing whitespace
        n = split(line, toks, /[[:space:]]+/)
        if (n >= 1 && toks[n] != "") last = toks[n]     # last token = declared name
    }
    $0 ~ re { print last; exit }
' "${HEADER}" 2>/dev/null)"

# Enclosing namespace(s): join every namespace opened before Instance() with ::.
ACCESSOR_NS="$(awk -v re="${INSTANCE_RE}" '
    match($0, /namespace[[:space:]]+[A-Za-z_][A-Za-z0-9_]*/) {
        n = substr($0, RSTART, RLENGTH)
        sub(/namespace[[:space:]]+/, "", n)
        ns = (ns == "") ? n : ns "::" n
    }
    $0 ~ re { print ns; exit }
' "${HEADER}" 2>/dev/null)"

# Fall back to the well-known names if parsing comes up empty.
ACCESSOR_CLASS="${ACCESSOR_CLASS:-IFireboltAccessor}"
ACCESSOR_NS="${ACCESSOR_NS:-Firebolt}"

# Open/close the (possibly nested) namespace. ACCESSOR_NS is '::'-joined, e.g.
# "Firebolt" or "A::B"; C++17 nested-namespace syntax handles both directly.
cat > "${BUILD_DIR}/firebolt_client_skeleton.cpp" <<EOF
// AUTO-GENERATED skeleton — do not edit. The namespace/class/return type below
// were parsed from <firebolt/firebolt.h> by build-skeleton.sh. It provides the
// single link-time symbol the test references; the real device
// libFireboltClient.so (same SONAME) supplies the implementation at runtime.
#include <firebolt/firebolt.h>
#include <cstdlib>

namespace ${ACCESSOR_NS}
{
// Defined INSIDE the namespace with the UNQUALIFIED class name so the return
// type is spelled with an unqualified decltype — writing it fully qualified as
// 'decltype(::NS::Class::Instance()) ::NS::Class::Instance()' makes the
// compiler misparse 'decltype(...)::' as a scope lookup on the (reference)
// decltype type. decltype keeps the return type tracking the header exactly.
decltype(${ACCESSOR_CLASS}::Instance()) ${ACCESSOR_CLASS}::Instance()
{
    // Never executed on-device (the real lib wins by SONAME). If this ever
    // runs, the skeleton was deployed by mistake — fail loudly.
    std::abort();
}
} // namespace ${ACCESSOR_NS}
EOF

INCLUDES=(
    "-I${SCRIPT_DIR}/include"
    "-I${GEN_DIR}"
    "-I${CLIENT_INC}"
    "-I${TRANSPORT_INC}"
)

# ---------------------------------------------------------------------------
# Build the skeleton shared library with the resolved SONAME.
# Default visibility so Instance() is exported.
# ---------------------------------------------------------------------------
${CXX} -std=c++17 -fPIC -O2 -Wno-psabi "${INCLUDES[@]}" \
    -shared -Wl,-soname,"${SONAME}" \
    "${BUILD_DIR}/firebolt_client_skeleton.cpp" \
    -o "${BUILD_DIR}/${SONAME}"

# Linker-name symlink (libFireboltClient.so -> libFireboltClient.so.<MAJOR>)
ln -sf "${SONAME}" "${BUILD_DIR}/libFireboltClient.so"

# ---------------------------------------------------------------------------
# Build the test binary, linking against the skeleton + GoogleTest.
#
# GoogleTest is linked STATICALLY (libgtest.a) so the binary carries the test
# framework inside it — the device does NOT need any gtest shared library.
# Only the skeleton (libFireboltClient, resolved by the real device lib at
# runtime) and base system libs (libstdc++, libc, libpthread — all present on
# the device) remain dynamic. -Wl,-Bstatic/-Bdynamic brackets gtest so just
# that archive is pulled in statically.
# ---------------------------------------------------------------------------
echo "[skeleton] Compiling and linking firebolt-native"
# Every src/*.cpp is compiled into the one binary (framework runtime, backend,
# main, and each module). The module is chosen at runtime via the interactive
# menu or --module=<Name>; headers live under include/.
#
# Size reduction:
#   -ffunction-sections/-fdata-sections + -Wl,--gc-sections lets the linker drop
#     every unreferenced function/data section (big win with static gtest, since
#     only the parts the tests touch are kept).
#   -Wl,-s strips the symbol table at link time when STRIP_BINARY=1.
#
# Path cleanup:
#   -fmacro-prefix-map rewrites __FILE__ so GoogleTest FAIL messages show a
#     relative path (e.g. src/VideoOutput.cpp:222) instead of the host's
#     absolute build path baked in at compile time.
SRCS=("${SCRIPT_DIR}"/src/*.cpp)
if [[ ! -e "${SRCS[0]}" || ! -d "${SCRIPT_DIR}/include" ]]; then
    echo "ERROR: no src/*.cpp or include/ next to the build scripts (${SCRIPT_DIR})." >&2
    echo "       Run build.sh from the full project folder, not from a copy of the scripts alone." >&2
    exit 1
fi
STRIP_LDFLAGS=()
if [[ "${STRIP_BINARY}" == "1" ]]; then
    STRIP_LDFLAGS=(-Wl,-s)
fi
${CXX} -std=c++17 -O2 -Wno-psabi \
    -ffunction-sections -fdata-sections \
    -fmacro-prefix-map="${SCRIPT_DIR}/=" \
    "${INCLUDES[@]}" \
    "${SRCS[@]}" \
    -L"${BUILD_DIR}" -lFireboltClient \
    -Wl,-Bstatic -lgtest -Wl,-Bdynamic \
    -lpthread \
    -Wl,--gc-sections \
    -Wl,-z,relro -Wl,-z,now \
    "${STRIP_LDFLAGS[@]}" \
    -o "${BUILD_DIR}/firebolt-native"

BIN="${BUILD_DIR}/firebolt-native"

# Belt-and-suspenders: if a cross 'strip' is available, strip again (harmless if
# already stripped via -Wl,-s). Derived from the compiler triple, e.g.
# arm-rdk-linux-gnueabi-g++ -> arm-rdk-linux-gnueabi-strip.
if [[ "${STRIP_BINARY}" == "1" ]]; then
    STRIP_TOOL="${STRIP:-}"
    if [[ -z "${STRIP_TOOL}" ]]; then
        case "${CXX}" in
            *-g++) STRIP_TOOL="${CXX%-g++}-strip" ;;
            *-gcc) STRIP_TOOL="${CXX%-gcc}-strip" ;;
            *)     STRIP_TOOL="strip" ;;
        esac
    fi
    if command -v "${STRIP_TOOL}" >/dev/null 2>&1; then
        "${STRIP_TOOL}" -s "${BIN}" 2>/dev/null || true
    fi
fi

echo "Built: ${BIN}"
echo "Deploy only the binary; the device provides ${SONAME}. Do NOT copy the skeleton .so."
if readelf -d "${BIN}" 2>/dev/null | grep -qi gtest; then
    echo "WARNING: gtest appears in DT_NEEDED; it should be linked statically." >&2
fi
