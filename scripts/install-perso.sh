#!/bin/bash
# Personal fork: build Release, sign it with the local self-signed identity
# "Crema Perso" (a stable identity, so the Accessibility grant survives
# rebuilds), and install it in /Applications in place of the running copy.
set -euo pipefail

cd "$(dirname "$0")/.."
IDENTITY="Crema Perso"
DERIVED="${TMPDIR:-/tmp}/crema-perso-build"
APP_BUILT="$DERIVED/Build/Products/Release/Crema.app"
APP_DEST="/Applications/Crema.app"

xcodebuild -project Crema.xcodeproj -scheme Crema -configuration Release \
    -derivedDataPath "$DERIVED" MARKETING_VERSION=2.0.1-perso build \
    | grep -E "error:|\*\* BUILD" || true
[[ -d "$APP_BUILT" ]] || { echo "build failed"; exit 1; }

# Inside-out, as release.sh does; never --deep with entitlements.
ADAPTER="$APP_BUILT/Contents/Resources/mediaremote-adapter"
for nested in "$ADAPTER/MediaRemoteAdapter.framework" "$ADAPTER/MediaRemoteAdapterTestClient" \
    "$APP_BUILT/Contents/Frameworks/Sparkle.framework"; do
    [[ -e "$nested" ]] && codesign --force --timestamp=none --sign "$IDENTITY" "$nested"
done
codesign --force --timestamp=none --options runtime \
    --entitlements Crema-SelfSigned.entitlements --sign "$IDENTITY" "$APP_BUILT"
codesign --verify --strict "$APP_BUILT"

osascript -e 'quit app "Crema"' 2>/dev/null || true
sleep 2
if [[ -d "$APP_DEST" ]]; then
    mv "$APP_DEST" "$HOME/.Trash/Crema-$(date +%s).app"
fi
ditto "$APP_BUILT" "$APP_DEST"
open -a "$APP_DEST"
echo "Installed $(defaults read "$APP_DEST/Contents/Info.plist" CFBundleShortVersionString)"
