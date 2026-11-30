#!/usr/bin/env bash
# Fetches a tagged release of Layout to ~/.config/rex/layout (or $LAYOUT_ROOT)
# and wires it into ~/.config/rex/init.lua. Safe to re-run: the init.lua
# snippet is only added once, and re-running updates the installed version.
#
# Usage:
#   ./install.sh            # latest tagged release
#   ./install.sh v0.2.0      # a specific release
#   LAYOUT_VERSION=v0.2.0 ./install.sh
set -euo pipefail

REPO_URL="https://github.com/jteer/rex-layout.git"
VERSION="${1:-${LAYOUT_VERSION:-latest}}"
DEST_DIR="${LAYOUT_ROOT:-$HOME/.config/rex/layout}"
INIT_LUA="$HOME/.config/rex/init.lua"
MARKER='require("layout.actions")'

if [ "$VERSION" = "latest" ]; then
  VERSION="$(git ls-remote --tags --refs "$REPO_URL" | sed 's,.*refs/tags/,,' | sort -V | tail -n1)"
  if [ -z "$VERSION" ]; then
    echo "No tagged releases found at $REPO_URL" >&2
    exit 1
  fi
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "Fetching Layout $VERSION..."
git clone --quiet --depth 1 --branch "$VERSION" "$REPO_URL" "$TMP_DIR/layout"
rm -rf "$TMP_DIR/layout/.git"
echo "$VERSION" > "$TMP_DIR/layout/.version"

mkdir -p "$(dirname "$DEST_DIR")"
rm -rf "$DEST_DIR"
mv "$TMP_DIR/layout" "$DEST_DIR"

touch "$INIT_LUA"
if ! grep -qF "$MARKER" "$INIT_LUA"; then
  cp "$INIT_LUA" "$INIT_LUA.bak"
  cat <<EOF >> "$INIT_LUA"

-- layout (added by install.sh)
package.path = "$DEST_DIR/?.lua;" .. package.path
$MARKER.register()
EOF
  if [ -n "${LAYOUT_KEYBIND:-}" ]; then
    echo "rex.bind(\"$LAYOUT_KEYBIND\", \"layout_capture\")" >> "$INIT_LUA"
  fi
  echo "Added Layout to $INIT_LUA (backup at $INIT_LUA.bak)"
else
  echo "Layout already wired into $INIT_LUA, skipping"
fi

rex config check
echo "Installed Layout $VERSION to $DEST_DIR."
echo "Run 'rex config reload' on the machine hosting the Rex server to finish."
