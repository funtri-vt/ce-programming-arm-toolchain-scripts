#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

if [[ ! -d "$NATIVE_CEDEV/lib" || ! -d "$NATIVE_CEDEV/include" ]]; then
  echo "Error: Prebuilt v15.0 sysroot not found in $NATIVE_CEDEV. Run 'make bootstrap' first." >&2
  exit 1
fi

rm -rf "$CEDEV_DIST/include" "$CEDEV_DIST/lib" "$CEDEV_DIST/meta"
mkdir -p "$CEDEV_DIST"

echo "==> Copying v15.0 eZ80 sysroot (include, lib, meta)..."
cp -R "$NATIVE_CEDEV/include" "$CEDEV_DIST/include"
cp -R "$NATIVE_CEDEV/lib"     "$CEDEV_DIST/lib"
cp -R "$NATIVE_CEDEV/meta"    "$CEDEV_DIST/meta"

echo "Sysroot ready at $CEDEV_DIST"