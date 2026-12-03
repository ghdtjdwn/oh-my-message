#!/bin/sh
# oh-my-message 한 줄 설치·업데이트 / one-line install and update:
#   curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
# 하는 일: Xcode Command Line Tools 확인 → 이 저장소를 ~/.oh-my-message에 받기(있으면 git pull) → scripts/install.sh 실행
# 환경 변수: OMM_DIR(받을 폴더, 기본 ~/.oh-my-message). install.sh의 환경 변수도 그대로 넘어감.
set -eu
DIR="${OMM_DIR:-$HOME/.oh-my-message}"
REPO="https://github.com/ghdtjdwn/oh-my-message.git"

[ "$(uname)" = Darwin ] || { echo "oh-my-message works on macOS only." >&2; exit 1; }
if ! xcode-select -p >/dev/null 2>&1 || ! command -v swiftc >/dev/null 2>&1; then
  xcode-select --install >/dev/null 2>&1 || true
  echo "Xcode Command Line Tools are needed (free, from Apple)."
  echo "Finish the install window that just opened (5-10 minutes), then run the same command again."
  echo "Xcode Command Line Tools가 필요합니다. 방금 뜬 설치 창을 끝낸 뒤(5~10분) 같은 명령을 다시 실행하세요."
  exit 1
fi
if [ -d "$DIR/.git" ]; then
  echo "Updating $DIR"
  git -C "$DIR" pull -q --ff-only
else
  echo "Downloading to $DIR"
  git clone -q "$REPO" "$DIR"
fi
exec "$DIR/scripts/install.sh"
