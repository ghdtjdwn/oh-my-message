#!/bin/sh
# macOS 앱 빌드: 화면 앱(~/Applications/<이름>.app) + 권한을 가진 에이전트(~/Library/Application Support/oh-my-message/oh-my-message Agent.app)
# 화면 앱 이름은 APP_NAME으로 바꿀 수 있음(기본 oh-my-message). 에이전트 이름·번들 id는 고정이라 화면 앱 이름을 바꿔도 권한이 유지됨.
# 화면 앱은 언제 다시 빌드해도 됨. 에이전트는 소스가 바뀔 때만 다시 빌드함:
#   에이전트가 다시 빌드되면 서명이 바뀌어 손쉬운 사용·전체 디스크 접근 권한을 에이전트에 다시 켜야 함.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="${APP_NAME:-oh-my-message}"
BUNDLE_ID="${BUNDLE_ID:-dev.ohmymessage.app}"
AGENT_NAME="oh-my-message Agent"
AGENT_ID="dev.ohmymessage.agent"
APP="$HOME/Applications/$APP_NAME.app"
AGENT_DIR="$HOME/Library/Application Support/oh-my-message"
AGENT="$AGENT_DIR/$AGENT_NAME.app"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 아이콘은 저장소의 macos/AppIcon.icns를 씀(다시 그리려면 macos/make-icon.sh)
cp "$HERE/AppIcon.icns" "$WORK/AppIcon.icns"

# bundle <경로> <실행 파일 이름> <번들 id> <소스> <추가 plist 키>
bundle() {
  rm -rf "$1"
  mkdir -p "$1/Contents/MacOS" "$1/Contents/Resources"
  cp "$WORK/AppIcon.icns" "$1/Contents/Resources/AppIcon.icns"
  swiftc -O -swift-version 5 -suppress-warnings -o "$1/Contents/MacOS/$2" "$4" -framework Cocoa -framework WebKit
  cat > "$1/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleName</key><string>$2</string>
  <key>CFBundleDisplayName</key><string>$2</string>
  <key>CFBundleIdentifier</key><string>$3</string>
  <key>CFBundleExecutable</key><string>$2</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSAppTransportSecurity</key><dict><key>NSAllowsLocalNetworking</key><true/></dict>
  $5
</dict></plist>
PLIST
  codesign --force --sign - "$1"
}

# 에이전트: 소스가 그대로면 건드리지 않음(권한 유지)
SRC_HASH="$(shasum -a 256 "$HERE/agent/main.swift" | cut -c1-16)"
if [ "$(cat "$AGENT/Contents/Resources/source-hash" 2>/dev/null || true)" != "$SRC_HASH" ]; then
  mkdir -p "$AGENT_DIR"
  bundle "$AGENT" "$AGENT_NAME" "$AGENT_ID" "$HERE/agent/main.swift" "<key>LSUIElement</key><true/>"
  echo "$SRC_HASH" > "$AGENT/Contents/Resources/source-hash"
  codesign --force --sign - "$AGENT"
  echo "built agent: $AGENT (grant Accessibility and Full Disk Access to this agent)"
else
  echo "agent unchanged: $AGENT"
fi

bundle "$APP" "$APP_NAME" "$BUNDLE_ID" "$HERE/main.swift" ""
echo "built $APP"
