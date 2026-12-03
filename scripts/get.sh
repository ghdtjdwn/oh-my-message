#!/bin/sh
# oh-my-message 한 줄 설치·업데이트 / one-line install and update:
#   curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
# 하는 일: Xcode Command Line Tools 확인(없으면 설치) → 이 저장소를 ~/.oh-my-message에 받기(있으면 git pull) → scripts/install.sh 실행
# 환경 변수: OMM_DIR(받을 폴더, 기본 ~/.oh-my-message). install.sh의 환경 변수도 그대로 넘어감.
set -eu
DIR="${OMM_DIR:-$HOME/.oh-my-message}"
REPO="https://github.com/ghdtjdwn/oh-my-message.git"

[ "$(uname)" = Darwin ] || { echo "oh-my-message works on macOS only." >&2; exit 1; }
# Xcode Command Line Tools(무료): git·swiftc·python3. /usr/bin/swiftc는 도구가 없어도 있는 대리 파일이라 xcrun으로 확인함
clt_ok() { xcode-select -p >/dev/null 2>&1 && xcrun --find swiftc >/dev/null 2>&1; }
if ! clt_ok; then
  echo "Installing Xcode Command Line Tools from Apple (free, 5-10 minutes). macOS may ask for your Mac password."
  echo "Apple의 Xcode Command Line Tools를 설치합니다(무료, 5~10분). Mac 암호를 물을 수 있습니다."
  # 창 없이 설치(Homebrew 설치 스크립트와 같은 방법): 이 파일이 있으면 softwareupdate가 도구를 목록에 보여 줌
  MARK=/tmp/.com.apple.dt.CommandLineTools.installondemand.in-progress
  touch "$MARK"
  LABEL="$(softwareupdate -l 2>/dev/null | grep -B 1 -E 'Command Line Tools' | awk -F'*' '/^ *\*/ {print $2}' | sed -e 's/^ *Label: //' -e 's/^ *//' | sort -V | tail -n 1)"
  if [ -n "$LABEL" ]; then
    sudo softwareupdate -i "$LABEL" || true
    clt_ok || sudo xcode-select --switch /Library/Developer/CommandLineTools || true
  fi
  rm -f "$MARK"
  if ! clt_ok; then
    # 안 되면 Apple 설치 창을 띄우고 끝날 때까지 기다림
    xcode-select --install >/dev/null 2>&1 || true
    echo "Click Install in the window that opened. This continues by itself when it finishes."
    echo "방금 뜬 창에서 설치를 누르세요. 끝나면 저절로 이어집니다."
    until clt_ok; do sleep 5; done
  fi
fi
if [ -d "$DIR/.git" ]; then
  echo "Updating $DIR"
  git -C "$DIR" pull -q --ff-only
else
  echo "Downloading to $DIR"
  git clone -q "$REPO" "$DIR"
fi
exec "$DIR/scripts/install.sh"
