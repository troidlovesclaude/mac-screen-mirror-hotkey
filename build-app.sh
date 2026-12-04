#!/bin/zsh
# Builds "Mirror Screen.app" from mirror-screen.applescript.
# The app runs as its own process, so macOS asks for the Accessibility permission for this app
# rather than for whichever app is in front when the keyboard shortcut is pressed.
# Rebuilding changes the app's signature, so the Accessibility permission must be granted again afterwards.
set -euo pipefail

here="${0:A:h}"
src="$here/mirror-screen.applescript"
app="$here/Mirror Screen.app"

[[ -f "$src" ]] || { echo "Script not found: $src" >&2; exit 1; }

rm -rf "$app"
osacompile -o "$app" "$src"

# Run as a background app: no Dock icon and no menu bar while it works.
/usr/libexec/PlistBuddy -c "Add :LSUIElement bool true" "$app/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier local.screen-mirror.mirror-screen" "$app/Contents/Info.plist" 2>/dev/null \
  || /usr/libexec/PlistBuddy -c "Add :CFBundleIdentifier string local.screen-mirror.mirror-screen" "$app/Contents/Info.plist"

# Editing Info.plist invalidates the signature, so sign again (ad hoc).
codesign --force --deep --sign - "$app"
codesign --verify --strict "$app"

echo "Built: $app"
