#!/bin/bash
set -euo pipefail

INSTALL=false
for arg in "$@"; do
    if [ "$arg" == "--install" ] || [ "$arg" == "-i" ]; then
        INSTALL=true
    fi
done

echo "==> Building xTerm in release mode..."
swift build -c release

APP_NAME="xTerm"
BUILD_DIR=".build/release"
OUTPUT_DIR="output"
APP_BUNDLE="${OUTPUT_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_BUNDLE}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"

echo "==> Packaging ${APP_BUNDLE}..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

# Copy binary
cp "${BUILD_DIR}/${APP_NAME}" "${MACOS_DIR}/${APP_NAME}"
chmod +x "${MACOS_DIR}/${APP_NAME}"

# Copy AppIcon if available
if [ -f "Resources/AppIcon.icns" ]; then
    echo "==> Copying AppIcon.icns into Resources..."
    cp "Resources/AppIcon.icns" "${RESOURCES_DIR}/AppIcon.icns"
fi

# Generate Info.plist
cat << 'EOF' > "${CONTENTS_DIR}/Info.plist"
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>xTerm</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIconName</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.youdroid.xterm</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>xTerm</string>
    <key>CFBundleDisplayName</key>
    <string>xTerm</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.developer-tools</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSLocalNetworkUsageDescription</key>
    <string>xTerm and terminal tools spawned inside it (such as ssh, hdc, and curl) require local network access to connect to LAN devices.</string>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF

# Prefer a stable Apple signing identity so macOS Local Network TCC/NECP permissions
# persist across rebuilds instead of breaking on every ad-hoc cdhash change.
SIGN_IDENTITY="${CODESIGN_IDENTITY:-}"
if [ -z "${SIGN_IDENTITY}" ]; then
    SIGN_IDENTITY="$(security find-identity -v -p codesigning 2>/dev/null | sed -nE 's/.*"((Apple Development|Developer ID Application): [^"]+)".*/\1/p' | head -n 1 || true)"
fi

if [ -n "${SIGN_IDENTITY}" ]; then
    echo "==> Signing ${APP_BUNDLE} with identity: ${SIGN_IDENTITY}"
    codesign --force --deep --sign "${SIGN_IDENTITY}" "${APP_BUNDLE}"
else
    echo "==> Warning: no Apple signing identity found; falling back to ad-hoc signature (macOS Local Network permission may reset after rebuilds)." >&2
    codesign --force --deep --sign - "${APP_BUNDLE}"
fi

echo "==> Successfully created and signed ${APP_BUNDLE}"
ls -lh "${MACOS_DIR}/${APP_NAME}"

if [ "$INSTALL" = true ]; then
    echo "==> Installing ${APP_NAME}.app to /Applications..."
    rm -rf "/Applications/${APP_NAME}.app"
    cp -R "${APP_BUNDLE}" /Applications/
    touch "/Applications/${APP_NAME}.app"
    echo "==> Successfully installed to /Applications/${APP_NAME}.app"
    if pgrep -x "${APP_NAME}" >/dev/null 2>&1; then
        echo "==> Note: ${APP_NAME} is currently running; quit and reopen it so macOS applies the updated signature and permissions."
    fi
fi
