#!/bin/sh
# 앱 아이콘(macos/AppIcon.icns) 다시 만들기: 테라코타 둥근 사각형 + 크림색 방사형 별. Chrome(없으면 Quick Look)으로 SVG를 PNG로 바꿈.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
# 아이콘: 테라코타 둥근 사각형 + 크림색 방사형 별 (직접 그린 것, 공식 로고 아님)
python3 - "$WORK/icon.svg" <<'PY'
import math, sys
rays = []
for i in range(12):
    a = math.radians(i * 30 + 8)
    r1, r2 = 70, (300 if i % 2 == 0 else 245)
    rays.append(f'<line x1="{r1*math.cos(a):.1f}" y1="{r1*math.sin(a):.1f}" x2="{r2*math.cos(a):.1f}" y2="{r2*math.sin(a):.1f}"/>')
open(sys.argv[1], "w").write(
    '<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">'
    '<rect x="100" y="100" width="824" height="824" rx="185" fill="#D97757"/>'
    '<g transform="translate(512 512)" stroke="#FAF9F5" stroke-width="58" stroke-linecap="round">'
    + "".join(rays) + "</g></svg>")
PY
CHROME="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if [ -x "$CHROME" ]; then
  "$CHROME" --headless=new --disable-gpu --user-data-dir="$WORK/prof" --hide-scrollbars --window-size=1024,1024 \
    --default-background-color=00000000 --screenshot="$WORK/icon.png" "file://$WORK/icon.svg" >/dev/null 2>&1
else
  qlmanage -t -s 1024 -o "$WORK" "$WORK/icon.svg" >/dev/null 2>&1 && mv "$WORK/icon.svg.png" "$WORK/icon.png"
fi
mkdir "$WORK/AppIcon.iconset"
for s in 16 32 128 256 512; do
  sips -z $s $s "$WORK/icon.png" --out "$WORK/AppIcon.iconset/icon_${s}x${s}.png" >/dev/null
  sips -z $((s*2)) $((s*2)) "$WORK/icon.png" --out "$WORK/AppIcon.iconset/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$WORK/AppIcon.iconset" -o "$WORK/AppIcon.icns"
cp "$WORK/AppIcon.icns" "$HERE/AppIcon.icns"
echo "wrote $HERE/AppIcon.icns"
