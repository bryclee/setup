#!/usr/bin/env bash
set -euo pipefail

# Install the forty macOS keyboard layout bundle (with custom template menu-bar icon)
# into ~/Library/Keyboard Layouts/.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

SRC_BUNDLE="$REPO_ROOT/keyboard/forty.bundle"
DEST_DIR="$HOME/Library/Keyboard Layouts"
DEST_BUNDLE="$DEST_DIR/forty.bundle"
LEGACY_LAYOUT="$DEST_DIR/forty.keylayout"

mkdir -p "$DEST_DIR"

# Remove legacy standalone .keylayout to avoid duplicate "forty" input sources
if [ -e "$LEGACY_LAYOUT" ] || [ -L "$LEGACY_LAYOUT" ]; then
  rm -f "$LEGACY_LAYOUT"
  echo "Removed legacy standalone layout: $LEGACY_LAYOUT"
fi

# Copy (rather than symlink) so macOS TextInputMenuAgent reliably loads the bundle and icon
rm -rf "$DEST_BUNDLE"
cp -R "$SRC_BUNDLE" "$DEST_BUNDLE"

echo "Installed $DEST_BUNDLE"
echo ""
echo "Note: macOS caches input source icons aggressively."
echo "If the new icon does not appear immediately:"
echo "  1. Run: killall TextInputMenuAgent"
echo "  2. In System Settings > Keyboard > Text Input > Input Sources, remove and re-add 'forty' (under English)."
echo "  3. Log out and back in (or restart) if macOS still serves the cached layout."
