#!/bin/bash
# Build the local Apple Silicon variant using Apple's Command Line Tools.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build.noindex
stage=$(mktemp -d "$PWD/build.noindex/local.XXXXXX")
mount="$stage/original"
app="$stage/Cajón local.app"
hdiutil attach -readonly -nobrowse -mountpoint "$mount" docs/descargas/Drawer-1.0.0.dmg >/dev/null
trap 'hdiutil detach "$mount" >/dev/null' EXIT
ditto "$mount/Drawer.app" "$app"
contents="$app/Contents"
sources=()
while IFS= read -r -d '' file; do
    sources+=("$file")
done < <(find App -name '*.swift' -print0)
xcrun swiftc -swift-version 5 -target arm64-apple-macos14.2 -parse-as-library "${sources[@]}" -o "$contents/MacOS/CajonLocal"
rm "$contents/MacOS/Drawer"
plutil -replace CFBundleIdentifier -string local.cajon.drawer "$contents/Info.plist"
plutil -replace CFBundleExecutable -string CajonLocal "$contents/Info.plist"
for plist in "$contents/Info.plist" "$contents"/Resources/*.lproj/InfoPlist.strings; do
    plutil -replace CFBundleName -string 'Cajón local' "$plist"
    plutil -replace CFBundleDisplayName -string 'Cajón local' "$plist"
done
agent="$contents/Library/LaunchAgents/local.cajon.drawer.agent.plist"
mv "$contents/Library/LaunchAgents/com.rackslabs.drawer.agent.plist" "$agent"
plutil -replace Label -string local.cajon.drawer.agent "$agent"
plutil -replace BundleProgram -string Contents/MacOS/CajonLocal "$agent"
plutil -replace AssociatedBundleIdentifiers.0 -string local.cajon.drawer "$agent"
codesign --force --sign - --options runtime "$app"
codesign --verify --strict "$app"
echo "$app"
