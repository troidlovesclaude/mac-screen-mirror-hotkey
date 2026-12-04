#!/bin/zsh
# Builds "Mirror Screen Hotkey.app" (the background helper that owns Shift+Command+,) and
# installs a LaunchAgent so it starts at login. Does not touch "Mirror Screen.app", so its
# Accessibility permission is kept.
set -euo pipefail

here="${0:A:h}"
src="$here/hotkey/main.swift"
app="$here/Mirror Screen Hotkey.app"
exe_name="MirrorScreenHotkey"
label="local.screen-mirror.hotkey"
agent="$HOME/Library/LaunchAgents/$label.plist"
uid="$(id -u)"

[[ -f "$src" ]] || { echo "Source not found: $src" >&2; exit 1; }
[[ -d "$here/Mirror Screen.app" ]] || { echo "Mirror Screen.app not found next to this script; build it first with build-app.sh" >&2; exit 1; }

# Stop a running copy before replacing it.
launchctl bootout "gui/$uid/$label" 2>/dev/null || true

rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
swiftc -O -o "$app/Contents/MacOS/$exe_name" "$src"

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>$exe_name</string>
  <key>CFBundleIdentifier</key><string>$label</string>
  <key>CFBundleName</key><string>Mirror Screen Hotkey</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$app"
codesign --verify --strict "$app"

mkdir -p "$HOME/Library/LaunchAgents"
cat > "$agent" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$label</string>
  <key>ProgramArguments</key>
  <array><string>$app/Contents/MacOS/$exe_name</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><dict><key>Crashed</key><true/></dict>
  <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
PLIST
plutil -lint "$agent"

launchctl bootstrap "gui/$uid" "$agent"
echo "Installed and started: $app"
