#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
require_host_tools

echo "==> Stripping ELF binaries in $BIN_DIST..."
for f in "$BIN_DIST"/*; do
  [[ -f "$f" && ! -L "$f" ]] || continue
  "$TARGET_STRIP" --strip-unneeded "$f" 2>/dev/null || true
done

echo "==> Creating $DIST_DIR/$PACKAGE_NAME..."
tar -czf "$DIST_DIR/$PACKAGE_NAME" -C "$DIST_DIR" CEdev
(cd "$DIST_DIR" && sha256sum "$PACKAGE_NAME" > "${PACKAGE_NAME}.sha256")

ls -lh "$DIST_DIR/$PACKAGE_NAME" "$DIST_DIR/${PACKAGE_NAME}.sha256"