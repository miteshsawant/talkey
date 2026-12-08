#!/usr/bin/env bash
# Builds a signed Release Talkey.app and packages it as build/Talkey-<version>.dmg
# with a drag-to-Applications window.
#
#   scripts/make-dmg.sh            build the app, then the DMG
#   scripts/make-dmg.sh --skip-build  package the last build
#
# Needs: Xcode, xcodegen (brew install xcodegen), python3. dmgbuild is installed
# into build/dmg-venv on first run. Signing uses App/Config/Local.xcconfig if present.
# Without a Developer ID the DMG can't be notarized; see README "Installing a beta DMG".
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
BUILD="$ROOT/build"
DERIVED="$BUILD/DerivedData"
APP="$DERIVED/Build/Products/Release/Talkey.app"
DMG_DIR="$ROOT/scripts/dmg"
mkdir -p "$BUILD"

if [[ "${1:-}" != "--skip-build" ]]; then
  echo "==> Generating Xcode project"
  (cd "$ROOT/App" && xcodegen --quiet)
  echo "==> Building Talkey (Release)"
  xcodebuild -project "$ROOT/App/Talkey.xcodeproj" -scheme Talkey -configuration Release \
    -destination 'platform=macOS,arch=arm64' -derivedDataPath "$DERIVED" \
    -allowProvisioningUpdates -quiet build
fi
[[ -d "$APP" ]] || { echo "No app at $APP. Run without --skip-build." >&2; exit 1; }

VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")
BUILDNUM=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$APP/Contents/Info.plist")
CHANNEL=$(/usr/libexec/PlistBuddy -c "Print TalkeyReleaseChannel" "$APP/Contents/Info.plist" 2>/dev/null || true)
LABEL="$VERSION"; [[ -n "$CHANNEL" ]] && LABEL="$VERSION-$CHANNEL.$BUILDNUM"
DMG="$BUILD/Talkey-$LABEL.dmg"

echo "==> Checking app signature"
codesign --verify --deep --strict "$APP"
IDENTITY=$(codesign -dvv "$APP" 2>&1 | sed -n 's/^Authority=//p' | head -1)
echo "    signed by: ${IDENTITY:-ad-hoc}"

echo "==> Preparing dmgbuild"
VENV="$BUILD/dmg-venv"
if [[ ! -x "$VENV/bin/dmgbuild" ]]; then
  python3 -m venv "$VENV"
  "$VENV/bin/pip" install --quiet "dmgbuild==1.6.5"
fi

echo "==> Making Retina background"
BG="$BUILD/dmg-background.tiff"
tiffutil -cathidpicheck "$DMG_DIR/background.png" "$DMG_DIR/background@2x.png" -out "$BG" >/dev/null

echo "==> Creating $DMG"
rm -f "$DMG"
"$VENV/bin/dmgbuild" -s "$DMG_DIR/settings.py" -D app="$APP" -D background="$BG" "Talkey $VERSION" "$DMG"

# Sign the disk image with the same certificate as the app, when it's a real one.
if [[ -n "$IDENTITY" && "$IDENTITY" != *"ad-hoc"* ]]; then
  codesign --force --sign "$IDENTITY" --timestamp=none "$DMG"
fi

if [[ "$IDENTITY" == "Developer ID Application"* && -n "${NOTARY_PROFILE:-}" ]]; then
  echo "==> Notarizing"
  xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
  xcrun stapler staple "$DMG"
else
  echo "    Not notarized (needs a Developer ID certificate and NOTARY_PROFILE)."
fi

echo "==> Done: $DMG ($(du -h "$DMG" | cut -f1))"
