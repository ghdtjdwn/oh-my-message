#!/bin/sh
# oh-my-message 설치 / install
#   ./scripts/install.sh
# 하는 일: 필요한 도구 확인 → 패치한 openkakao-cli 받기(없으면 빌드) → instagram-cli 설치(선택) → 도우미 빌드 → omm 연결 → 앱 빌드 → 앱 열기
# 다시 실행해도 안전함(업데이트할 때도 git pull 후 다시 실행). 이 폴더를 지우면 앱이 동작하지 않음.
# 환경 변수: APP_NAME(앱 이름, 기본 oh-my-message), OMM_BUILD_ENGINE=1(엔진을 받지 않고 직접 빌드), OMM_SKIP_INSTAGRAM=1(인스타 건너뜀), OMM_INSTAGRAM=1(Homebrew가 없으면 묻지 않고 설치), OMM_NO_OPEN=1(끝나고 앱을 열지 않음)
set -eu
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"  # 방금 설치했거나 셸에 등록 안 된 Homebrew도 찾음
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="${APP_NAME:-oh-my-message}"
BIN="$HOME/.local/bin"
WORK="${OMM_BUILD_DIR:-$HOME/.cache/oh-my-message/build}"
OPENKAKAO_TAG="$(cat "$ROOT/patches/openkakao-cli/TAG")"  # 패치가 기준으로 삼는 버전
ENGINE_URL="https://github.com/ghdtjdwn/oh-my-message/releases/download/engine"

# Homebrew가 없을 때 인스타그램용으로 설치할지: OMM_INSTAGRAM=1이면 묻지 않고 설치, 터미널이 없으면 건너뜀
want_homebrew() {
  [ "${OMM_INSTAGRAM:-0}" = 1 ] && return 0
  ( exec </dev/tty ) 2>/dev/null || return 1
  printf '\nInstagram DMs need Homebrew (free, about 5 minutes, asks for your Mac password).\n인스타그램 DM에는 Homebrew가 필요합니다(무료, 약 5분, Mac 암호 필요).\nInstall it now? 지금 설치할까요? [y/N] '
  read -r ans </dev/tty || return 1
  case "$ans" in [yY]*) return 0 ;; *) return 1 ;; esac
}
say() { printf '\n\033[1m==> %s\033[0m\n' "$1"; }
die() { printf '\n\033[31m%s\033[0m\n' "$1" >&2; exit 1; }

[ "$(uname)" = Darwin ] || die "oh-my-message works on macOS only."
MACOS="$(sw_vers -productVersion)"
[ "${MACOS%%.*}" -ge 13 ] || die "macOS 13 or later is needed (this Mac: $MACOS)."
command -v swiftc >/dev/null 2>&1 && command -v git >/dev/null 2>&1 || die "Xcode Command Line Tools are needed: xcode-select --install"
command -v python3 >/dev/null 2>&1 || die "python3 is needed: xcode-select --install"
python3 -c 'import sys; sys.exit(sys.version_info < (3, 9))' || die "Python 3.9 or later is needed."
[ -d /Applications/KakaoTalk.app ] || echo "Note: KakaoTalk for Mac is not installed. Get it from the App Store to use KakaoTalk."

ENGINE="$("$ROOT/scripts/engine-name.sh")"
say "KakaoTalk engine: $ENGINE (openkakao-cli $OPENKAKAO_TAG + patches for English KakaoTalk UI and KakaoTalk 26.5)"
mkdir -p "$WORK" "$BIN"
# 실행 파일을 제자리 덮어쓰면 macOS가 서명이 바뀐 파일을 강제 종료(-9)함: 새 파일로 바꿔 넣음
put_engine() { cp "$1" "$BIN/openkakao-cli.new" && mv -f "$BIN/openkakao-cli.new" "$BIN/openkakao-cli" && echo "$ENGINE" > "$WORK/engine"; }
if [ -x "$BIN/openkakao-cli" ] && [ "$(cat "$WORK/engine" 2>/dev/null || true)" = "$ENGINE" ]; then
  echo "Already installed."
elif [ "${OMM_BUILD_ENGINE:-0}" != 1 ] && curl -fsSL -o "$WORK/engine.tar.gz" "$ENGINE_URL/$ENGINE.tar.gz" 2>/dev/null; then
  # GitHub Actions가 같은 패치로 빌드해 둔 파일(.github/workflows/engine.yml). Rust 없이 몇 초면 끝남
  rm -rf "$WORK/engine-dl" && mkdir -p "$WORK/engine-dl"
  tar -xzf "$WORK/engine.tar.gz" -C "$WORK/engine-dl"
  put_engine "$WORK/engine-dl/openkakao-cli"
  echo "Downloaded the prebuilt engine."
else
  echo "No prebuilt engine for these patches yet: building it from source with Rust (a few minutes)."
  if ! command -v cargo >/dev/null 2>&1; then
    command -v brew >/dev/null 2>&1 || die "Rust is needed to build it. Install Homebrew (https://brew.sh), then run this again."
    echo "Installing Rust with Homebrew (brew install rust)…"
    brew install rust
  fi
  [ -d "$WORK/openkakao-cli/.git" ] || git clone -q https://github.com/JungHoonGhae/openkakao-cli.git "$WORK/openkakao-cli"
  (
    cd "$WORK/openkakao-cli"
    git am --abort >/dev/null 2>&1 || true
    git fetch -q --tags
    git checkout -q -f "$OPENKAKAO_TAG"
    git -c user.name=oh-my-message -c user.email=oh-my-message@localhost am -q "$ROOT"/patches/openkakao-cli/*.patch
    cargo build --release -q
  )
  put_engine "$WORK/openkakao-cli/target/release/openkakao-cli"
fi
"$BIN/openkakao-cli" --version

if [ "${OMM_SKIP_INSTAGRAM:-0}" = 1 ]; then
  say "Instagram: skipped (OMM_SKIP_INSTAGRAM=1)"
elif command -v instagram-cli >/dev/null 2>&1; then
  say "Instagram: instagram-cli $(instagram-cli --version 2>/dev/null) is installed"
elif ! command -v brew >/dev/null 2>&1 && ! want_homebrew; then
  say "Instagram: skipped (needs Homebrew). KakaoTalk works without it. For Instagram later: OMM_INSTAGRAM=1 and the same install command."
else
  if ! command -v brew >/dev/null 2>&1; then
    say "Installing Homebrew (free, used for Instagram, about 5 minutes)"
    # 암호를 먼저 받아 둠(sudo -v): NONINTERACTIVE 설치는 암호를 묻지 않고 실패함
    { sudo -v && NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; } ||
      echo "Homebrew could not be installed. KakaoTalk still works; see https://brew.sh for Instagram."
  fi
  say "Instagram: installing instagram-cli (optional, used for Instagram DMs)"
  command -v brew >/dev/null 2>&1 && brew tap supreme-gg-gg/tap && brew install instagram-cli || echo "instagram-cli could not be installed. KakaoTalk still works; run this script again later for Instagram."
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
echo "Keep this folder ($ROOT): the app runs from it."
echo "Update later: run the install command again (or git pull && ./scripts/install.sh in this folder)."
[ "${OMM_NO_OPEN:-0}" = 1 ] || open "$HOME/Applications/$APP_NAME.app"
