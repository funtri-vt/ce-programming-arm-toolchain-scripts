#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
UPSTREAM_DIR="$ROOT_DIR/upstream"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"
CEDEV_DIST="$DIST_DIR/CEdev"
BIN_DIST="$CEDEV_DIST/bin"

NATIVE_CEDEV="${NATIVE_CEDEV:-$ROOT_DIR/CEdev-toolchain/CEdev}"
PACKAGE_NAME="${PACKAGE_NAME:-CEdev-Linux-arm64.tar.gz}"

JOBS="${JOBS:-$(nproc 2>/dev/null || echo 4)}"
LLVM_LINK_JOBS="${LLVM_LINK_JOBS:-2}"
PORTABLE_LINKS="${PORTABLE_LINKS:-1}"

HOST_ARCH="$(uname -m)"
if [[ "$HOST_ARCH" == "aarch64" || "$HOST_ARCH" == "arm64" ]]; then
  IS_CROSS=0
  HOST_TRIPLE="${HOST_TRIPLE:-aarch64-linux-gnu}"
  TARGET_CC="${CC:-gcc}"
  TARGET_CXX="${CXX:-g++}"
  TARGET_STRIP="${STRIP:-strip}"
else
  IS_CROSS=1
  HOST_TRIPLE="${HOST_TRIPLE:-aarch64-linux-gnu}"
  TARGET_CC="${CC:-${HOST_TRIPLE}-gcc}"
  TARGET_CXX="${CXX:-${HOST_TRIPLE}-g++}"
  TARGET_STRIP="${STRIP:-${HOST_TRIPLE}-strip}"
fi

COMMON_CFLAGS="${COMMON_CFLAGS:--O2 -DNDEBUG}"
COMMON_C_LDFLAGS=""
COMMON_CXX_LDFLAGS=""
if [[ "$PORTABLE_LINKS" -eq 1 ]]; then
  COMMON_C_LDFLAGS="-static-libgcc"
  COMMON_CXX_LDFLAGS="-static-libgcc -static-libstdc++"
fi

require_host_tools() {
  local missing=()
  for tool in "$TARGET_CC" "$TARGET_CXX" "$TARGET_STRIP" make cmake ninja flex bison python3; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      missing+=("$tool")
    fi
  done
  if [[ ${#missing[@]} -gt 0 ]]; then
    echo "Error: Missing tools: ${missing[*]}" >&2
    echo "Run 'make bootstrap' first." >&2
    exit 1
  fi
  BUILD_TRIPLE="$(gcc -dumpmachine)"
  if [[ "$IS_CROSS" -eq 0 ]]; then
    HOST_TRIPLE="$BUILD_TRIPLE"
  fi
  echo "Build: $BUILD_TRIPLE | Host target: $HOST_TRIPLE (IS_CROSS=$IS_CROSS)"
  echo "Compiler: $($TARGET_CC --version | head -n 1)"
}