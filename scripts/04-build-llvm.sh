#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
require_host_tools

LLVM_SRC="$UPSTREAM_DIR/llvm-project/llvm"
LLVM_NATIVE_BUILD="$BUILD_DIR/llvm-native"
LLVM_ARM64_BUILD="$BUILD_DIR/llvm-arm64"
mkdir -p "$LLVM_ARM64_BUILD" "$BIN_DIST"

EXTRA_CMAKE_ARGS=()
if command -v ccache >/dev/null 2>&1; then
  EXTRA_CMAKE_ARGS+=(
    -DCMAKE_C_COMPILER_LAUNCHER=ccache
    -DCMAKE_CXX_COMPILER_LAUNCHER=ccache
  )
fi

if [[ "$IS_CROSS" -eq 1 ]]; then
  mkdir -p "$LLVM_NATIVE_BUILD"
  echo "==> [1/2] Building native llvm-tblgen and clang-tblgen..."
  cmake -G Ninja -S "$LLVM_SRC" -B "$LLVM_NATIVE_BUILD" \
    -DCMAKE_BUILD_TYPE=Release \
    -DLLVM_TARGETS_TO_BUILD="" \
    -DLLVM_EXPERIMENTAL_TARGETS_TO_BUILD="Z80" \
    -DLLVM_ENABLE_PROJECTS="clang" \
    -DLLVM_INCLUDE_TESTS=OFF \
    -DLLVM_INCLUDE_EXAMPLES=OFF \
    -DLLVM_INCLUDE_BENCHMARKS=OFF \
    -DLLVM_INCLUDE_DOCS=OFF \
    "${EXTRA_CMAKE_ARGS[@]}"

  ninja -C "$LLVM_NATIVE_BUILD" -j"$JOBS" llvm-tblgen clang-tblgen

  EXTRA_CMAKE_ARGS+=(
    -DCMAKE_CROSSCOMPILING=ON
    -DCMAKE_SYSTEM_NAME=Linux
    -DCMAKE_SYSTEM_PROCESSOR=aarch64
    -DCMAKE_C_COMPILER="$TARGET_CC"
    -DCMAKE_CXX_COMPILER="$TARGET_CXX"
    -DLLVM_HOST_TRIPLE="$HOST_TRIPLE"
    -DLLVM_NATIVE_TOOL_DIR="$LLVM_NATIVE_BUILD/bin"
  )
  echo "==> [2/2] Cross-compiling ez80-clang and ez80-link for $HOST_TRIPLE..."
else
  echo "==> Building ez80-clang and ez80-link natively on $HOST_TRIPLE..."
fi

cmake -G Ninja -S "$LLVM_SRC" -B "$LLVM_ARM64_BUILD" \
  -DCMAKE_BUILD_TYPE=Release \
  -DLLVM_TARGETS_TO_BUILD="" \
  -DLLVM_EXPERIMENTAL_TARGETS_TO_BUILD="Z80" \
  -DLLVM_DEFAULT_TARGET_TRIPLE="ez80-none-elf" \
  -DLLVM_ENABLE_PROJECTS="clang" \
  -DLLVM_ENABLE_THREADS=ON \
  -DLLVM_ENABLE_PIC=ON \
  -DLLVM_ENABLE_ZLIB=OFF \
  -DLLVM_ENABLE_ZSTD=OFF \
  -DLLVM_ENABLE_TERMINFO=OFF \
  -DLLVM_ENABLE_LIBXML2=OFF \
  -DLLVM_BUILD_TOOLS=OFF \
  -DLLVM_INCLUDE_TESTS=OFF \
  -DLLVM_INCLUDE_EXAMPLES=OFF \
  -DLLVM_INCLUDE_BENCHMARKS=OFF \
  -DLLVM_INCLUDE_DOCS=OFF \
  -DLLVM_PARALLEL_LINK_JOBS="$LLVM_LINK_JOBS" \
  -DCLANG_ENABLE_ARCMT=OFF \
  -DCLANG_ENABLE_STATIC_ANALYZER=OFF \
  -DCMAKE_EXE_LINKER_FLAGS="$COMMON_CXX_LDFLAGS" \
  "${EXTRA_CMAKE_ARGS[@]}"

ninja -C "$LLVM_ARM64_BUILD" -j"$JOBS" clang llvm-link

# -L dereferences bin/clang -> bin/clang-<ver> symlinks
cp -L "$LLVM_ARM64_BUILD/bin/clang"     "$BIN_DIST/ez80-clang"
cp -L "$LLVM_ARM64_BUILD/bin/llvm-link" "$BIN_DIST/ez80-link"
chmod +x "$BIN_DIST/ez80-clang" "$BIN_DIST/ez80-link"

echo "ez80-clang and ez80-link installed to $BIN_DIST"