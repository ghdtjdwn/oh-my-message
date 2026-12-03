#!/bin/sh
# oh-my-message 설치 / install
#   ./scripts/install.sh
# 하는 일: 필요한 도구 확인 → 패치한 openkakao-cli 받기(없으면 빌드) → instagram-cli 설치(선택) → 도우미 빌드 → omm 연결 → 앱 빌드 → 앱 열기
# 다시 실행해도 안전함(업데이트할 때도 git pull 후 다시 실행). 이 폴더를 지우면 앱이 동작하지 않음.
# 환경 변수: APP_NAME(앱 이름, 기본 oh-my-message), OMM_BUILD_ENGINE=1(엔진을 받지 않고 직접 빌드), OMM_SKIP_INSTAGRAM=1(인스타 건너뜀), OMM_INSTAGRAM=1(Homebrew가 없으면 묻지 않고 설치), OMM_NO_OPEN=1(끝나고 앱을 열지 않음), OMM_YES=1(안내 후 묻지 않고 설치), OMM_NO_STATS=1(설치 횟수 세기 끔)
set -eu
PATH="$PATH:/opt/homebrew/bin:/usr/local/bin"  # 방금 설치했거나 셸에 등록 안 된 Homebrew도 찾음
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="${APP_NAME:-oh-my-message}"
BIN="$HOME/.local/bin"
WORK="${OMM_BUILD_DIR:-$HOME/.cache/oh-my-message/build}"
OPENKAKAO_TAG="$(cat "$ROOT/patches/openkakao-cli/TAG")"  # 패치가 기준으로 삼는 버전
ENGINE_URL="https://github.com/ghdtjdwn/oh-my-message/releases/download/engine"

# 안내 언어: macOS 첫 번째 언어가 한국어면 한국어
KO=0; case "$(defaults read -g AppleLanguages 2>/dev/null | sed -n 2p)" in *'"ko'*) KO=1 ;; esac
B="$(printf '\033[1m')"; D="$(printf '\033[2m')"; C="$(printf '\033[36m')"; G="$(printf '\033[32m')"; R="$(printf '\033[0m')"
LINE="${D}────────────────────────────────────────────────────────────${R}"
has_tty() { ( exec </dev/tty ) 2>/dev/null; }
# 설치·업데이트 횟수: GitHub 릴리스 stats의 빈 파일을 받기만 함(GitHub가 다운로드 수를 셈). 보내는 정보 없음. CI·OMM_NO_STATS=1이면 안 함
count() { [ -z "${CI:-}" ] && [ "${OMM_NO_STATS:-0}" != 1 ] || return 0; (curl -fsL -o /dev/null -m 10 "https://github.com/ghdtjdwn/oh-my-message/releases/download/stats/$1" >/dev/null 2>&1 &) ; }
# 묻기: 터미널이 없으면(자동 실행) 묻지 않고 기본값으로 진행
ask_yes() {  # ask_yes <질문>: [Y/n], Return은 예
  [ "${OMM_YES:-0}" = 1 ] && return 0
  has_tty || return 0
  printf '%s [Y/n] ' "$1"; read -r ans </dev/tty || return 1
  case "$ans" in [nN]*) return 1 ;; *) return 0 ;; esac
}

# 인스타그램 도구를 설치할지: OMM_INSTAGRAM=1이면 묻지 않고 설치. 업데이트이거나 터미널이 없으면 건너뜀
want_instagram() {
  [ "${OMM_INSTAGRAM:-0}" = 1 ] && return 0
  [ "$UPDATE" = 1 ] && return 1
  has_tty || return 1
  echo
  if [ $KO = 1 ]; then
    echo "  ${B}인스타그램 DM도 쓸까요?${R} (선택)"
    echo "  ${D}instagram-cli를 그 제작자의 Homebrew 저장소(supreme-gg-gg/tap)에서 설치하고, Homebrew가 그 저장소를 믿도록 등록합니다."
    command -v brew >/dev/null 2>&1 || echo "  Homebrew(Mac용 무료 프로그램 관리자, brew.sh)가 없어서 먼저 설치합니다. 약 5분, Mac 암호가 필요합니다."
    echo "  비공식 API라 인스타그램이 계정 인증을 요청할 수 있습니다.${R}"
    printf '  설치할까요? 카카오톡만 쓰면 Return으로 건너뛰세요. [y/N] '
  else
    echo "  ${B}Use Instagram DMs too?${R} (optional)"
    echo "  ${D}This installs instagram-cli from its maker's Homebrew tap (supreme-gg-gg/tap) and marks that tap as trusted in Homebrew."
    command -v brew >/dev/null 2>&1 || echo "  Homebrew (a free package manager for macOS, brew.sh) is missing, so it's installed first. About 5 minutes, needs your Mac password."
    echo "  It's an unofficial API, so Instagram may ask you to verify your account.${R}"
    printf '  Install it? Press Return to skip if you only use KakaoTalk. [y/N] '
  fi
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

AGENT_APP="$HOME/Library/Application Support/oh-my-message/oh-my-message Agent.app"
UPDATE=0; [ -x "$BIN/omm" ] && [ -d "$AGENT_APP" ] && UPDATE=1
AGENT_BEFORE="$(cat "$AGENT_APP/Contents/Resources/source-hash" 2>/dev/null || true)"
if [ "$UPDATE" = 1 ]; then
  if [ $KO = 1 ]; then
    printf '\n%s\n  %s\n  %s\n%s\n' "$LINE" "${B}oh-my-message 업데이트${R}" "${D}이미 설치돼 있어 새 버전으로 바꿉니다. 설정과 권한은 그대로이고, 실행 중인 앱은 다시 시작합니다.${R}" "$LINE"
    Q="  업데이트할까요?"; NO="  업데이트하지 않았습니다."
  else
    printf '\n%s\n  %s\n  %s\n%s\n' "$LINE" "${B}Updating oh-my-message${R}" "${D}It's already installed, so this swaps in the new version. Settings and permissions stay; a running app restarts.${R}" "$LINE"
    Q="  Update?"; NO="  Not updated."
  fi
  ask_yes "$Q" || { echo "$NO"; exit 1; }
else
if [ $KO = 1 ]; then cat <<EOF

${LINE}
  ${B}oh-my-message 설치${R}
${LINE}
  ${C}설치하면 이 Mac에 생기는 것${R}
    • 카카오톡 엔진    ${D}~/.local/bin/openkakao-cli${R}
                       ${D}GitHub에 미리 빌드해 둔 파일을 받습니다(없으면 직접 빌드)${R}
    • omm 명령         ${D}~/.local/bin/omm${R}
    • 앱               ${D}~/Applications/$APP_NAME.app${R}
    • 에이전트         ${D}~/Library/Application Support/oh-my-message/${R}
    • 설정·캐시        ${D}~/.cache/oh-my-message/${R}
    • 인스타그램 도구  ${D}선택. 설치 중에 따로 묻습니다${R}

  ${C}앱을 쓰는 동안 자동으로 일어나는 일${R}
    • 앱을 열면 에이전트가 백그라운드에서 이 Mac 안에서만 열리는 서버(127.0.0.1:8765)를 띄웁니다.
      ${D}앱을 닫아도 계속 돌고, 로그아웃하거나 재시동하면 꺼집니다. 로그인할 때 저절로 켜지지는 않습니다.${R}
    • 카카오톡 창을 화면 밖에 숨겨 두고, 손쉬운 사용으로 대화를 읽고 보냅니다.
      ${D}지금 보는 방 말고 열려 있던 카카오톡 채팅창은 닫습니다. 카카오톡 메인 창은 그대로입니다.${R}
    • 방을 열면 카카오톡·인스타그램에서도 ${B}읽음${R}으로 표시됩니다.
    • 새 메시지가 온 방을 알려고 macOS 알림 센터 기록을 읽습니다.
    • 대화 내용은 디스크에 저장하지 않고, 카카오톡·인스타그램 말고 다른 곳으로 보내지 않습니다.
    • 설치·업데이트·제거 횟수를 세려고 GitHub에서 빈 파일을 하나 받습니다.
      ${D}보내는 정보는 없고, 엔진을 받을 때와 같습니다. 끄려면 OMM_NO_STATS=1${R}

  ${C}알아 둘 것${R}
    • 권한(손쉬운 사용·전체 디스크 접근)은 설치가 바꾸지 않습니다. 앱을 처음 열 때 직접 켭니다.
    • 개인이 만든 비공식 도구입니다. 카카오·Meta 약관과 회사 규정은 직접 확인하세요.
    • 지우기: ${D}$ROOT/scripts/uninstall.sh${R}
${LINE}
EOF
else cat <<EOF

${LINE}
  ${B}Installing oh-my-message${R}
${LINE}
  ${C}What gets added to this Mac${R}
    • KakaoTalk engine  ${D}~/.local/bin/openkakao-cli${R}
                        ${D}downloaded prebuilt from GitHub (built here if there is none)${R}
    • omm command       ${D}~/.local/bin/omm${R}
    • App               ${D}~/Applications/$APP_NAME.app${R}
    • Agent             ${D}~/Library/Application Support/oh-my-message/${R}
    • Settings, caches  ${D}~/.cache/oh-my-message/${R}
    • Instagram tools   ${D}optional. You're asked separately${R}

  ${C}What happens by itself while you use it${R}
    • Opening the app starts the agent, which runs a server only this Mac can reach (127.0.0.1:8765).
      ${D}It keeps running after you close the app and stops when you log out or restart. It doesn't start at login.${R}
    • KakaoTalk windows are kept off screen, and chats are read and sent through Accessibility.
      ${D}KakaoTalk chat windows other than the chat you're viewing are closed. The main KakaoTalk window stays.${R}
    • Opening a chat marks it as ${B}read${R} in KakaoTalk and Instagram too.
    • It reads the macOS Notification Center history to know which chat got a new message.
    • Messages are never written to disk and go nowhere but KakaoTalk and Instagram.
    • To count installs, updates and uninstalls, it downloads one empty file from GitHub.
      ${D}Nothing is sent; it's the same as downloading the engine. Turn off with OMM_NO_STATS=1${R}

  ${C}Good to know${R}
    • The install doesn't touch permissions. You turn on Accessibility and Full Disk Access when the app first opens.
    • This is an unofficial personal project. Check Kakao's and Meta's terms and your company's rules yourself.
    • Uninstall: ${D}$ROOT/scripts/uninstall.sh${R}
${LINE}
EOF
fi
if [ $KO = 1 ]; then Q="  설치할까요?"; NO="  설치하지 않았습니다. 아무것도 바뀌지 않았습니다."; else Q="  Install?"; NO="  Not installed. Nothing was changed."; fi
ask_yes "$Q" || { echo "$NO"; exit 1; }
fi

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
elif ! want_instagram; then
  say "Instagram: skipped. KakaoTalk works without it. To add it later, run the install command with OMM_INSTAGRAM=1."
else
  if ! command -v brew >/dev/null 2>&1; then
    say "Installing Homebrew (free, used for Instagram, about 5 minutes)"
    # 암호를 먼저 받아 둠(sudo -v): NONINTERACTIVE 설치는 암호를 묻지 않고 실패함
    { sudo -v && NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"; } ||
      echo "Homebrew could not be installed. KakaoTalk still works; see https://brew.sh for Instagram."
  fi
  say "Instagram: installing instagram-cli from supreme-gg-gg/tap"
  if command -v brew >/dev/null 2>&1 && brew tap supreme-gg-gg/tap; then
    # 새 Homebrew는 믿는다고 등록한 tap의 formula만 설치함(brew trust). 이 명령이 없는 예전 Homebrew는 그냥 설치됨
    brew trust --formula supreme-gg-gg/tap/instagram-cli >/dev/null 2>&1 || true
    brew install instagram-cli || echo "instagram-cli could not be installed. KakaoTalk still works; run the install command with OMM_INSTAGRAM=1 later."
  else
    echo "instagram-cli could not be installed. KakaoTalk still works; run the install command with OMM_INSTAGRAM=1 later."
  fi
fi
command -v instagram-cli >/dev/null 2>&1 && ! command -v ffmpeg >/dev/null 2>&1 && echo "Optional: brew install ffmpeg to send mov and other videos to Instagram."

say "KakaoTalk window helper"
swiftc -O -swift-version 5 -suppress-warnings -o "$ROOT/helpers/kakao-axwatch/kakao-axwatch.new" "$ROOT/helpers/kakao-axwatch/main.swift"
mv -f "$ROOT/helpers/kakao-axwatch/kakao-axwatch.new" "$ROOT/helpers/kakao-axwatch/kakao-axwatch"

say "omm command"
chmod +x "$ROOT/omm"
ln -sf "$ROOT/omm" "$BIN/omm"
"$BIN/omm" selftest

say "App ($APP_NAME)"
APP_NAME="$APP_NAME" "$ROOT/macos/build.sh"

AGENT_AFTER="$(cat "$AGENT_APP/Contents/Resources/source-hash" 2>/dev/null || true)"
if [ "$UPDATE" = 1 ]; then
  # 새 코드로 다시 시작: 실행 중인 앱을 닫고, 에이전트가 바뀌었으면 에이전트를, 아니면 서버만 끔(에이전트가 5초 안에 서버를 다시 띄움)
  osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
  if [ "$AGENT_BEFORE" != "$AGENT_AFTER" ]; then pkill -f "$AGENT_APP" 2>/dev/null || true; fi
  pkill -TERM -f "$BIN/omm serve" 2>/dev/null || true  # 이 사용자의 서버만(경로로 구분)
  if [ $KO = 1 ]; then
    printf '\n%s\n  %s\n' "$LINE" "${G}${B}✓ 업데이트 끝${R}"
    [ "$AGENT_BEFORE" != "$AGENT_AFTER" ] && echo "  ${B}이번 업데이트는 에이전트가 바뀌어 권한을 다시 켜야 합니다.${R} 앱 안내를 따라 ${B}oh-my-message Agent${R}에 손쉬운 사용과 전체 디스크 접근을 켜세요. 목록에 예전 항목이 있으면 − 로 지우고 다시 넣으세요."
    printf '%s\n' "$LINE"
  else
    printf '\n%s\n  %s\n' "$LINE" "${G}${B}✓ Updated${R}"
    [ "$AGENT_BEFORE" != "$AGENT_AFTER" ] && echo "  ${B}This update changed the agent, so permissions need turning on again.${R} Follow the app to turn on Accessibility and Full Disk Access for ${B}oh-my-message Agent${R}. If an old entry is listed, remove it with − and add it again."
    printf '%s\n' "$LINE"
  fi
  count update
  [ "${OMM_NO_OPEN:-0}" = 1 ] || { sleep 1; open "$HOME/Applications/$APP_NAME.app"; }
  exit 0
fi
if [ $KO = 1 ]; then cat <<EOF

${LINE}
  ${G}${B}✓ 설치 끝${R}
${LINE}
  ${C}이제 할 일${R}
    1. 카카오톡을 켜고 로그인해 둡니다.
    2. 앱(${B}$APP_NAME${R})이 열리면 안내에 따라 ${B}oh-my-message Agent${R}에
       손쉬운 사용과 전체 디스크 접근을 켭니다. 앱이나 터미널이 아니라 에이전트에 켜야 합니다.

  ${C}나중에${R}
    • 업데이트        같은 설치 명령을 다시 실행  ${D}(직접 받았다면 이 폴더에서 git pull && ./scripts/install.sh)${R}
    • 백그라운드 끄기 ${D}pkill -f "oh-my-message Agent"${R}  ${D}(앱을 다시 열면 다시 켜짐)${R}
    • 지우기          ${D}$ROOT/scripts/uninstall.sh${R}
    • 이 폴더는 지우지 마세요. 앱이 여기서 실행됩니다: ${D}$ROOT${R}
${LINE}
EOF
else cat <<EOF

${LINE}
  ${G}${B}✓ Installed${R}
${LINE}
  ${C}Next${R}
    1. Open KakaoTalk and sign in.
    2. When the app (${B}$APP_NAME${R}) opens, follow it to turn on Accessibility and
       Full Disk Access for ${B}oh-my-message Agent${R}. The agent, not the app or Terminal.

  ${C}Later${R}
    • Update          run the install command again  ${D}(installed by hand: git pull && ./scripts/install.sh here)${R}
    • Stop background ${D}pkill -f "oh-my-message Agent"${R}  ${D}(opening the app starts it again)${R}
    • Uninstall       ${D}$ROOT/scripts/uninstall.sh${R}
    • Keep this folder. The app runs from it: ${D}$ROOT${R}
${LINE}
EOF
fi
count install
[ "${OMM_NO_OPEN:-0}" = 1 ] || open "$HOME/Applications/$APP_NAME.app"
