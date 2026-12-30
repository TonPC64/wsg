#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
MODE="standalone"
TARGET_PATH="$ROOT/build"
HOST_BUNDLE_ID="io.github.wsg.widget-host"
VERSION="0.6.1"
MIN_MACOS="14.0"

if [ "${1:-}" = "--embed" ]; then
  if [ -z "${2:-}" ]; then
    echo "Usage: $0 --embed /path/to/WSG.app [host-bundle-id]" >&2
    exit 1
  fi
  MODE="embed"
  APP_DIR="$2"
  HOST_BUNDLE_ID="${3:-io.github.wsg.desktop}"
else
  OUT="${1:-$ROOT/build}"
  APP_DIR="$OUT/WSG Widget.app"
  rm -rf "$APP_DIR"
fi

if [ "$MODE" = "embed" ] && [ -f "$APP_DIR/Contents/Info.plist" ]; then
  detected_id="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP_DIR/Contents/Info.plist" 2>/dev/null || true)"
  detected_ver="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_DIR/Contents/Info.plist" 2>/dev/null || true)"
  [ -n "$detected_id" ] && HOST_BUNDLE_ID="$detected_id"
  [ -n "$detected_ver" ] && VERSION="$detected_ver"
fi

APPEX_NAME="WSGWidgetExtension.appex"
APPEX_DIR="$APP_DIR/Contents/PlugIns/$APPEX_NAME"
EXT_BUNDLE_ID="${HOST_BUNDLE_ID}.disk-widget"
ARCH="$(uname -m)"
TARGET="${ARCH}-apple-macos${MIN_MACOS}"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

rm -rf "$APPEX_DIR"
mkdir -p "$APPEX_DIR/Contents/MacOS" "$APPEX_DIR/Contents/Resources"

EXT_SOURCES=(
  "$ROOT/Sources/Shared/DiskSnapshot.swift"
  "$ROOT/Sources/Shared/DiskWidgetView.swift"
  "$ROOT/Sources/WidgetExtension/WSGWidget.swift"
  "$ROOT/Sources/WidgetExtension/WSGWidgetBundle.swift"
)

SDK_ROOT="$(xcrun --show-sdk-path --sdk macosx)"
TOOLCHAIN_DIR="$(dirname "$(dirname "$(xcrun -f swiftc)")")"
XCODE_VER="$(xcodebuild -version | awk '/Build version/{print $3}')"

echo "Building $APPEX_NAME ($EXT_BUNDLE_ID) for $TARGET..."
PROTOCOLS_FILE="$WORK_DIR/protocols.json"
cat > "$PROTOCOLS_FILE" <<'JSON'
["AppIntent","WidgetConfigurationIntent","AppEntity","TransientAppEntity","AppEnum","EntityQuery","EnumerableEntityQuery","AppShortcutsProvider","IntentValueQuery","FileEntity"]
JSON

CONST_VALS_PATH="$WORK_DIR/WSGWidgetExtension.swiftconstvalues"
CONST_VALS_LIST="$WORK_DIR/const_vals.list"
SOURCE_LIST="$WORK_DIR/sources.list"
printf '%s\n' "$CONST_VALS_PATH" > "$CONST_VALS_LIST"
printf '%s\n' "${EXT_SOURCES[@]}" > "$SOURCE_LIST"

swiftc \
  -O \
  -whole-module-optimization \
  -parse-as-library \
  -emit-object \
  -module-name WSGWidgetExtension \
  -target "$TARGET" \
  -sdk "$SDK_ROOT" \
  -application-extension \
  -Xfrontend -const-gather-protocols-file -Xfrontend "$PROTOCOLS_FILE" \
  -emit-const-values-path "$CONST_VALS_PATH" \
  -o "$WORK_DIR/WSGWidgetExtension.o" \
  "${EXT_SOURCES[@]}"

swiftc \
  -O \
  -target "$TARGET" \
  -sdk "$SDK_ROOT" \
  -application-extension \
  -framework SwiftUI \
  -framework WidgetKit \
  -framework AppIntents \
  -Xlinker -e -Xlinker _NSExtensionMain \
  -o "$APPEX_DIR/Contents/MacOS/WSGWidgetExtension" \
  "$WORK_DIR/WSGWidgetExtension.o"

echo "Extracting AppIntents metadata..."
xcrun appintentsmetadataprocessor \
  --output "$APPEX_DIR/Contents/Resources" \
  --toolchain-dir "$TOOLCHAIN_DIR" \
  --module-name WSGWidgetExtension \
  --sdk-root "$SDK_ROOT" \
  --xcode-version "$XCODE_VER" \
  --platform-family macOS \
  --deployment-target "$MIN_MACOS" \
  --target-triple "$TARGET" \
  --source-file-list "$SOURCE_LIST" \
  --swift-const-vals-list "$CONST_VALS_LIST" \
  --force \
  --no-app-shortcuts-localization

cat > "$APPEX_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleDisplayName</key>
  <string>WSG Disk Guard</string>
  <key>CFBundleExecutable</key>
  <string>WSGWidgetExtension</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>${EXT_BUNDLE_ID}</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>WSGWidgetExtension</string>
  <key>CFBundlePackageType</key>
  <string>XPC!</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>LSMinimumSystemVersion</key>
  <string>${MIN_MACOS}</string>
  <key>NSExtension</key>
  <dict>
    <key>NSExtensionPointIdentifier</key>
    <string>com.apple.widgetkit-extension</string>
  </dict>
</dict>
</plist>
PLIST

ENTITLEMENTS_FILE="$WORK_DIR/WSGWidgetExtension.entitlements"
cat > "$ENTITLEMENTS_FILE" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>com.apple.security.app-sandbox</key>
  <true/>
</dict>
</plist>
PLIST

if [ -f "$APP_DIR/Contents/Resources/AppIcon.icns" ]; then
  cp "$APP_DIR/Contents/Resources/AppIcon.icns" "$APPEX_DIR/Contents/Resources/AppIcon.icns"
elif [ -f "$ROOT/../desktop/assets/app-icon.png" ]; then
  ICONSET="$WORK_DIR/AppIcon.iconset"
  mkdir -p "$ICONSET"
  for size in 16 32 128 256 512; do
    sips -z "$size" "$size" "$ROOT/../desktop/assets/app-icon.png" --out "$ICONSET/icon_${size}x${size}.png" >/dev/null
    retina=$((size * 2))
    if [ "$retina" -le 512 ]; then
      sips -z "$retina" "$retina" "$ROOT/../desktop/assets/app-icon.png" --out "$ICONSET/icon_${size}x${size}@2x.png" >/dev/null
    fi
  done
  iconutil -c icns "$ICONSET" -o "$APPEX_DIR/Contents/Resources/AppIcon.icns"
fi

if [ "$MODE" = "standalone" ]; then
  mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"
  if [ -f "$APPEX_DIR/Contents/Resources/AppIcon.icns" ]; then
    cp "$APPEX_DIR/Contents/Resources/AppIcon.icns" "$APP_DIR/Contents/Resources/AppIcon.icns"
  fi
  echo "Building WSG Widget.app for $TARGET..."
  swiftc \
    -O \
    -target "$TARGET" \
    -framework SwiftUI \
    -o "$APP_DIR/Contents/MacOS/WSGWidgetHost" \
    "$ROOT/Sources/Shared/DiskSnapshot.swift" \
    "$ROOT/Sources/Shared/DiskWidgetView.swift" \
    "$ROOT/Sources/HostApp/WSGWidgetHostApp.swift"

  cat > "$APP_DIR/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key>
  <string>en</string>
  <key>CFBundleDisplayName</key>
  <string>WSG Widget</string>
  <key>CFBundleExecutable</key>
  <string>WSGWidgetHost</string>
  <key>CFBundleIconFile</key>
  <string>AppIcon</string>
  <key>CFBundleIdentifier</key>
  <string>${HOST_BUNDLE_ID}</string>
  <key>CFBundleInfoDictionaryVersion</key>
  <string>6.0</string>
  <key>CFBundleName</key>
  <string>WSG Widget</string>
  <key>CFBundlePackageType</key>
  <string>APPL</string>
  <key>CFBundleShortVersionString</key>
  <string>${VERSION}</string>
  <key>CFBundleVersion</key>
  <string>${VERSION}</string>
  <key>LSMinimumSystemVersion</key>
  <string>${MIN_MACOS}</string>
  <key>NSHighResolutionCapable</key>
  <true/>
</dict>
</plist>
PLIST
fi

codesign --force --sign - --entitlements "$ENTITLEMENTS_FILE" "$APPEX_DIR"
codesign --force --sign - "$APP_DIR"
echo "Done: $APPEX_DIR"
