#!/bin/sh
# oh-my-message 제거 / uninstall: 앱·에이전트·omm 명령·설정과 캐시를 지우고 권한 기록을 정리함.
# openkakao-cli(~/.local/bin/openkakao-cli), instagram-cli, KakaoTalk 앱과 로그인은 그대로 둠.
set -eu
APP_NAME="${APP_NAME:-oh-my-message}"
AGENT_DIR="$HOME/Library/Application Support/oh-my-message"
# 숨겨 둔 카카오톡 창을 원래 자리로 꺼냄(서버가 떠 있을 때: 창 위치 기록과 권한이 그쪽에 있음)
TOKEN="$(cat "$HOME/.cache/oh-my-message/token" 2>/dev/null || true)"
[ -n "$TOKEN" ] && curl -s -m 15 -X POST -H "X-Token: $TOKEN" -H "Content-Type: application/json" \
  -d '{"hide_kakao":false}' http://127.0.0.1:8765/settings >/dev/null 2>&1 || true
osascript -e "tell application \"$APP_NAME\" to quit" >/dev/null 2>&1 || true
pkill -f "$AGENT_DIR/oh-my-message Agent.app" 2>/dev/null || true
pkill -f "python.*omm serve" 2>/dev/null || true  # "omm serve"만 쓰면 이 문자열을 담은 다른 프로세스까지 잡힘
rm -rf "$HOME/Applications/$APP_NAME.app" "$AGENT_DIR" "$HOME/.cache/oh-my-message"
[ -L "$HOME/.local/bin/omm" ] && rm -f "$HOME/.local/bin/omm"
for id in dev.ohmymessage.agent dev.ohmymessage.app; do
  tccutil reset All "$id" >/dev/null 2>&1 || true
done
defaults delete dev.ohmymessage.app >/dev/null 2>&1 || true
# 제거 횟수: GitHub 릴리스 stats의 빈 파일을 받기만 함(보내는 정보 없음)
[ -z "${CI:-}" ] && [ "${OMM_NO_STATS:-0}" != 1 ] && curl -fsL -o /dev/null -m 10 https://github.com/ghdtjdwn/oh-my-message/releases/download/stats/uninstall >/dev/null 2>&1 || true
echo "oh-my-message is removed. This folder can be deleted too."
echo "Also remove: ~/.local/bin/openkakao-cli (KakaoTalk engine) and, if you like, brew uninstall instagram-cli."
