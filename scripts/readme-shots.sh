#!/bin/sh
# README 스크린샷: 데모 서버(가짜 방·대화)에 붙인 실제 앱 창을 찍음. 실제 카톡·인스타·설정은 건드리지 않음.
#   scripts/readme-shots.sh [출력 폴더, 기본 docs/images]
# 필요: 빌드된 앱(macos/build.sh), 이 터미널의 화면 기록 권한
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-$ROOT/docs/images}"
APP="$HOME/Applications/${APP_NAME:-oh-my-message}.app"
PORT=8766
WORK="$(mktemp -d)"
mkdir -p "$OUT"

OMM_DATA="$WORK/data" OMM_DEMO=1 python3 "$ROOT/omm" demo $PORT >"$WORK/demo.log" 2>&1 &
DEMO=$!
trap 'kill $DEMO 2>/dev/null; rm -rf "$WORK"' EXIT
for _ in $(seq 1 50); do [ -s "$WORK/data/token" ] && break; sleep 0.1; done
TOKEN="$(cat "$WORK/data/token")"
settings() { curl -s -H "X-Token: $TOKEN" -H "Content-Type: application/json" -d "$1" "http://127.0.0.1:$PORT/settings" >/dev/null; }

cat > "$WORK/winid.swift" <<'SWIFT'
import CoreGraphics
let pid = Int32(CommandLine.arguments[1])!
let list = (CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]]) ?? []
let mine = list.filter { ($0[kCGWindowOwnerPID as String] as? Int32) == pid && ($0[kCGWindowLayer as String] as? Int) == 0 }
if let w = mine.first { print(w[kCGWindowNumber as String] as! Int) }
SWIFT
swiftc -O -o "$WORK/winid" "$WORK/winid.swift"
defaults write dev.ohmymessage.app "NSWindow Frame demo" "200 120 1280 800 0 0 1920 1080"

# shot <파일> <디자인> <밝기> <설정 JSON> [앱 인자…]
shot() {
  name=$1 theme=$2 look=$3 extra=$4; shift 4
  settings "{\"theme\":\"$theme\",$extra}"
  open -n "$APP" --args --port $PORT --appearance "$look" "$@"
  sleep 4
  pid=$(pgrep -n -f "$APP/Contents/MacOS/.*--port $PORT")
  id=$("$WORK/winid" "$pid")
  screencapture -x -l "$id" "$OUT/$name.png"
  kill "$pid"; sleep 1
  echo "$OUT/$name.png"
}
for lang in en ko; do
  sfx=$([ $lang = ko ] && echo "-ko" || true)
  shot hero$sfx code dark "\"lang\":\"$lang\",\"tutorial_done\":true" --open "k:점심 메이트 🍱"
  shot look-claude$sfx claude light "\"lang\":\"$lang\",\"tutorial_done\":true" --open "i:demo-ig-1"
  shot look-chatgpt$sfx chatgpt light "\"lang\":\"$lang\",\"tutorial_done\":true" --open "k:지민"
  shot settings$sfx code dark "\"lang\":\"$lang\",\"tutorial_done\":true" --open "k:프로젝트 스터디" --panel
  shot tutorial$sfx code dark "\"lang\":\"$lang\",\"tutorial_done\":false"
done
