#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
require_host_tools

BINUTILS_BUILD="$BUILD_DIR/binutils-arm64"
mkdir -p "$BINUTILS_BUILD" "$CEDEV_DIST"
cd "$BINUTILS_BUILD"

if [[ ! -f Makefile ]]; then
  echo "==> Configuring binutils-gdb (z80-none-elf -> $HOST_TRIPLE)..."
  CC="$TARGET_CC" \
  CXX="$TARGET_CXX" \
  STRIP="$TARGET_STRIP" \
  "$UPSTREAM_DIR/binutils-gdb/configure" \
    --prefix="$CEDEV_DIST" \
    --target=z80-none-elf \
    --build="$BUILD_TRIPLE" \
    --host="$HOST_TRIPLE" \
    --disable-gdb \
    --disable-gdbserver \
    --disable-sim \
    --disable-nls \
    --disable-werror \
    --disable-plugins \
    --disable-shared \
    --enable-static \
    --with-system-zlib=no \
    MAKEINFO=true \
    CFLAGS="$COMMON_CFLAGS" \
    CXXFLAGS="$COMMON_CFLAGS" \
    LDFLAGS="$COMMON_C_LDFLAGS"
fi

echo "==> Building and installing gas, ld, and full binutils..."
make all-gas all-ld all-binutils -j"$JOBS" MAKEINFO=true
make install-gas install-ld install-binutils MAKEINFO=true

echo "Binutils installed to $BIN_DIST"