#!/bin/sh
# oh-my-message 설치 / install
#   ./scripts/install.sh
# 하는 일: 필요한 도구 확인 → 패치한 openkakao-cli 빌드 → instagram-cli 설치(선택) → 도우미 빌드 → omm 연결 → 앱 빌드 → 앱 열기
# 다시 실행해도 안전함(업데이트할 때도 git pull 후 다시 실행). 이 폴더를 지우면 앱이 동작하지 않음.
# 환경 변수: APP_NAME(앱 이름, 기본 oh-my-message), OMM_SKIP_INSTAGRAM=1(인스타 건너뜀), OMM_NO_OPEN=1(끝나고 앱을 열지 않음)
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="${APP_NAME:-oh-my-message}"
BIN="$HOME/.local/bin"
WORK="${OMM_BUILD_DIR:-$HOME/.cache/oh-my-message/build}"
OPENKAKAO_TAG="v1.19.4"  # patches/openkakao-cli 가 기준으로 삼는 버전

say() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
die() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

[ "$(uname)" = Darwin ] || die "oh-my-message works on macOS only."
MACOS="$(sw_vers -productVersion)"
[ "${MACOS%%.*}" -ge 13 ] || die "macOS 13 or later is needed (this Mac: $MACOS)."
command -v brew >/dev/null 2>&1 || die "Homebrew is needed: https://brew.sh"
command -v swiftc >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || die "Xcode Command Line Tools are needed: xcode-select --install"
command -v python3 >/dev/null 2>&1 || die "python3 is needed: xcode-select --install"
python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' || die "Python 3.9 or later is needed."
[ -d /Applications/KakaoTalk.app ] || echo "Note: KakaoTalk for Mac is not installed. Get it from the App Store to use KakaoTalk."

say "KakaoTalk engine: openkakao-cli $OPENKAKAO_TAG + patches (English KakaoTalk UI, KakaoTalk 26.5)"
if ! command -v cargo >/dev/null 2>&1; then
  echo "Rust is needed to build it. Installing with Homebrew (brew install rust)…"
  brew install rust
fi
mkdir -p "$WORK" "$BIN"
[ -d "$WORK/openkakao-cli/.git" ] || git clone -q https://github.com/JungHoonGhae/openkakao-cli.git "$WORK/openkakao-cli"
(
  cd "$WORK/openkakao-cli"
  git am --abort >/dev/null 2>&1 || true
  git fetch -q --tags
  git checkout -q -f "$OPENKAKAO_TAG"
  git -c user.name=oh-my-message -c user.email=oh-my-message@localhost am -q "$ROOT"/patches/openkakao-cli/*.patch
  cargo build --release -q
  # 실행 파일을 제자리 덮어쓰면 macOS가 서명이 바뀐 파일을 강제 종료(-9)함: 새 파일로 바꿔 넣음
  cp target/release/openkakao-cli "$BIN/openkakao-cli.new"
  mv -f "$BIN/openkakao-cli.new" "$BIN/openkakao-cli"
)
"$BIN/openkakao-cli" --version

if [ "${OMM_SKIP_INSTAGRAM:-0}" = 1 ]; then
  say "Instagram: skipped (OMM_SKIP_INSTAGRAM=1)"
elif command -v instagram-cli >/dev/null 2>&1; then
  say "Instagram: instagram-cli $(instagram-cli --version 2>/dev/null) is installed"
else
  say "Instagram: installing instagram-cli (optional, used for Instagram DMs)"
  brew tap supreme-gg-gg/tap && brew install instagram-cli || echo "instagram-cli could not be installed. KakaoTalk still works; run this script again later for Instagram."
fi
command -v ffmpeg >/dev/null 2>&1 || echo "Optional: brew install ffmpeg to send mov and other videos to Instagram."

say "KakaoTalk window helper"
swiftc -O -swift-version 5 -suppress-warnings -o "$ROOT/helpers/kakao-axwatch/kakao-axwatch.new" "$ROOT/helpers/kakao-axwatch/main.swift"
mv -f "$ROOT/helpers/kakao-axwatch/kakao-axwatch.new" "$ROOT/helpers/kakao-axwatch/kakao-axwatch"

say "omm command"
chmod +x "$ROOT/omm"
ln -sf "$ROOT/omm" "$BIN/omm"
"$BIN/omm" selftest

say "App ($APP_NAME)"
APP_NAME="$APP_NAME" "$ROOT/macos/build.sh"

say "Done"
echo "App: ~/Applications/$APP_NAME.app (it is also in Launchpad/Spotlight)."
echo "The first launch walks you through permissions, KakaoTalk and Instagram."
echo "Keep this folder ($ROOT): the app runs from it. Update later with: git pull && ./scripts/install.sh"
[ "${OMM_NO_OPEN:-0}" = 1 ] || open "$HOME/Applications/$APP_NAME.app"
