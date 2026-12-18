#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

HOST_ARCH="$(uname -m)"
PKGS=(build-essential pkg-config python3 flex bison texinfo ninja-build cmake curl ccache)
if [[ "$HOST_ARCH" != "aarch64" && "$HOST_ARCH" != "arm64" ]]; then
  PKGS+=(gcc-aarch64-linux-gnu g++-aarch64-linux-gnu binutils-aarch64-linux-gnu)
fi

if command -v apt-get >/dev/null 2>&1; then
  echo "==> Installing build dependencies: ${PKGS[*]}..."
  if [[ "$(id -u)" -eq 0 ]]; then
    apt-get update && apt-get install -y "${PKGS[@]}"
  else
    sudo apt-get update && sudo apt-get install -y "${PKGS[@]}"
  fi
else
  echo "Note: Non-apt system detected. Ensure these packages are installed: ${PKGS[*]}"
fi

echo "==> Initializing git submodules..."
git submodule update --init --recursive --depth 1

# Reuse the prebuilt v15.0 CEdev release for target eZ80 include/lib/meta
if [[ ! -d "$ROOT_DIR/CEdev-toolchain/CEdev/lib" ]]; then
  echo "==> Downloading CEdev v15.0 sysroot..."
  curl -fsSL "https://github.com/CE-Programming/toolchain/releases/download/v15.0/CEdev-Linux.tar.gz" \
    -o "$ROOT_DIR/CEdev-Linux.tar.gz"
  mkdir -p "$ROOT_DIR/CEdev-toolchain"
  tar -xzf "$ROOT_DIR/CEdev-Linux.tar.gz" -C "$ROOT_DIR/CEdev-toolchain"
  rm -f "$ROOT_DIR/CEdev-Linux.tar.gz"
fi

echo "==> Bootstrap complete. Run 'make all' to build CEdev for Linux arm64."