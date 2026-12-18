#!/usr/bin/env bash
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"
require_host_tools

TOOLCHAIN_BUILD="$BUILD_DIR/toolchain-arm64"
WRAPPER_DIR="$BUILD_DIR/wrappers-arm64"
mkdir -p "$BIN_DIST" "$WRAPPER_DIR"

# Mirror upstream layout so ../../src/common.mk resolves cleanly
rm -rf "$TOOLCHAIN_BUILD"
mkdir -p "$TOOLCHAIN_BUILD/src"
cp "$UPSTREAM_DIR/toolchain/src/common.mk" "$TOOLCHAIN_BUILD/src/common.mk"
cp -R "$UPSTREAM_DIR/toolchain/tools"        "$TOOLCHAIN_BUILD/tools"

# Strip x86-specific flags that upstream Makefiles may inject
write_wrapper() {
  local out="$1" compiler="$2" ldflags="$3"
  cat > "$out" <<EOF
#!/usr/bin/env bash
args=()
compile_only=0
for arg in "\$@"; do
  case "\$arg" in
    -c|-E|-S|-M|-MM)
      compile_only=1
      args+=("\$arg")
      ;;
    -mfpmath=*|-msse|-msse*|-mssse3|-mavx|-mavx*|-march=*|-mtune=*|-DUSE_SSE|-DUSE_SSE=*)
      ;;
    *)
      args+=("\$arg")
      ;;
  esac
done

if [[ "\$compile_only" -eq 1 ]]; then
  exec "$compiler" -DUSE_SSE=0 $COMMON_CFLAGS "\${args[@]}"
else
  exec "$compiler" -DUSE_SSE=0 $COMMON_CFLAGS "\${args[@]}" $ldflags
fi
EOF
  chmod +x "$out"
}

write_wrapper "$WRAPPER_DIR/cc-wrap.sh"  "$TARGET_CC"  "$COMMON_C_LDFLAGS"
write_wrapper "$WRAPPER_DIR/cxx-wrap.sh" "$TARGET_CXX" "$COMMON_CXX_LDFLAGS"

KNOWN_TOOLS=(cedev-obj convbin convimg convfont cedev-config)

for tool in "${KNOWN_TOOLS[@]}"; do
  TOOL_DIR="$TOOLCHAIN_BUILD/tools/$tool"
  if [[ ! -d "$TOOL_DIR" ]]; then
    echo "Warning: $TOOL_DIR not found, skipping." >&2
    continue
  fi
  echo "==> Building $tool..."
  make -C "$TOOL_DIR" -j"$JOBS" \
    CC="$WRAPPER_DIR/cc-wrap.sh" \
    CXX="$WRAPPER_DIR/cxx-wrap.sh" \
    STRIP=true

  BIN_PATH="$(find "$TOOL_DIR" -maxdepth 2 -type f -name "$tool" -print -quit)"
  if [[ -z "$BIN_PATH" ]]; then
    echo "Error: Could not locate compiled binary '$tool' in $TOOL_DIR" >&2
    exit 1
  fi
  cp "$BIN_PATH" "$BIN_DIST/$tool"
  chmod +x "$BIN_DIST/$tool"
done

# Flag any additional Makefiles under tools/ not covered by KNOWN_TOOLS
for dir in "$TOOLCHAIN_BUILD/tools"/*/; do
  name="$(basename "$dir")"
  [[ -f "$dir/Makefile" ]] || continue
  if [[ " ${KNOWN_TOOLS[*]} " != *" $name "* ]]; then
    echo "Note: Extra tool directory with Makefile found (not built): tools/$name"
  fi
done

echo "CE tools installed to $BIN_DIST"