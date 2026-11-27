#!/bin/sh
# 앱 아이콘(macos/AppIcon.icns) 다시 만들기: 남색 둥근 사각형 + 흰 말풍선 + 프롬프트(›_). 메시지인데 코드처럼 보이는 앱. Chrome(없으면 Quick Look)으로 SVG를 PNG로 바꿈.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
cat > "$WORK/icon.svg" <<'SVG'
<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#3B3F58"/><stop offset="1" stop-color="#1E2030"/></linearGradient></defs><rect x="100" y="100" width="824" height="824" rx="185" fill="url(#g)"/><path d="M300 300h424a76 76 0 0 1 76 76v228a76 76 0 0 1-76 76H492l-112 92v-92h-80a76 76 0 0 1-76-76V376a76 76 0 0 1 76-76z" fill="#F5F5F7"/><path d="M380 410l90 80-90 80" fill="none" stroke="#5B5FE9" stroke-width="56" stroke-linecap="round" stroke-linejoin="round"/><path d="M520 570h150" stroke="#5B5FE9" stroke-width="56" stroke-linecap="round"/></svg>
SVG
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
