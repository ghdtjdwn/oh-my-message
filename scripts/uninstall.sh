#!/bin/sh
# oh-my-message 제거 / uninstall: 앱·에이전트·omm 명령·설정과 캐시를 지우고 권한 기록을 정리함.
# openkakao-cli(~/.local/bin/openkakao-cli), instagram-cli, KakaoTalk 앱과 로그인은 그대로 둠.
set -eu
APP_NAME="${APP_NAME:-oh-my-message}"
AGENT_DIR="$HOME/Library/Application Support/oh-my-message"
osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
pkill -f "$AGENT_DIR/oh-my-message Agent.app" 2>/dev/null || true
pkill -f "omm serve" 2>/dev/null || true
rm -rf "$HOME/Applications/$APP_NAME.app" "$AGENT_DIR" "$HOME/.cache/oh-my-message"
[ -L "$HOME/.local/bin/omm" ] && rm -f "$HOME/.local/bin/omm"
for id in dev.ohmymessage.agent dev.ohmymessage.app; do
  tccutil reset All "$id" >/dev/null 2>&1 || true
done
defaults delete dev.ohmymessage.app >/dev/null 2>&1 || true
echo "oh-my-message is removed. This folder can be deleted too."
echo "Also remove: ~/.local/bin/openkakao-cli (KakaoTalk engine) and, if you like, brew uninstall instagram-cli."
