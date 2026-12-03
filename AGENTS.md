# oh-my-message — 작업 안내 (사람·에이전트 공통)

카카오톡과 인스타그램 DM을 Claude Code / Claude / ChatGPT 모양 창에서 주고받는 macOS 도구. 서비스 이름 oh-my-message, 명령 `omm`.
사용자 문서는 README.md(한국어)·README.en.md(영어). 이 파일은 코드를 고치는 사람·에이전트용 안내다.

## 구조

| 경로 | 역할 |
|---|---|
| `omm` | Python. 웹 서버(`omm serve`), 카톡·인스타 연결, 터미널 모드(`omm`, `omm tail`, `omm repl`), 자체 점검(`omm selftest`, 화면 JS 문법까지) |
| `web/index.html` | 화면(HTML·CSS·JS 한 파일). 서버가 `__TOKEN__`·`__NAME__` 등만 바꿔 보냄 |
| `macos/main.swift` | 화면 앱. WKWebView로 `http://127.0.0.1:8765/?app=1`을 띄움. 창 투명도·창 끌기·더블클릭 최대화 신호 처리 |
| `macos/agent/main.swift` | 에이전트(백그라운드 앱). `omm serve`를 띄우고 죽으면 다시 띄움. 손쉬운 사용·전체 디스크 접근 권한은 여기에 줌 |
| `macos/build.sh` | 두 앱 빌드. `APP_NAME`으로 이름 변경. 에이전트는 소스가 바뀔 때만 다시 빌드 |
| `helpers/kakao-axwatch/` | 채팅창마다 대화 목록 줄 수 변화 감시(새 메시지 신호), 카톡 창 숨기기·꺼내기, 닫힌 메인 창 다시 띄우기 |
| `helpers/igd.mjs` | 인스타 상주 도우미: 로그인한 InstagramClient로 받은편지함·읽기·보내기(JSON 한 줄)와 실시간 새 메시지 |
| `helpers/iglogin.mjs` | 인스타 로그인: 단계 사이에 클라이언트를 유지해 인증 앱·SMS·백업·이메일 보안·보안 확인 코드를 이어 받고, 성공하면 실제 호출로 세션 검증 |
| `helpers/igmedia.mjs` | 인스타 DM 사진·동영상 전송(실험 기능, 기본 꺼짐) |
| `patches/openkakao-cli/` | openkakao-cli v1.19.4에 거는 패치: 영어 카톡 UI, 카톡 26.5 전송 버튼, 파일 이름 읽기, 영어 검색 버튼, 메뉴 없이 Return으로 방 열기, `ax-chats --limit`, Return도 안 먹으면 보낸 척하지 않고 글을 거둬들임, 단톡방 @멘션 목록이 첫 Return을 먹으면(입력창이 멘션 표시 U+FFFC로 바뀜) 한 번 더 Return |
| `scripts/get.sh` | 한 줄 설치·업데이트(`curl … \| sh`): Command Line Tools 없으면 묻고 설치 → `~/.oh-my-message`에 clone/pull → `install.sh` |
| `scripts/install.sh` | 설치·업데이트: 바뀌는 것·자동 동작 안내 후 동의, 엔진 받기(없으면 Rust 빌드), 인스타그램은 묻고 설치(Homebrew·`brew trust`), 앱 빌드. 이미 설치돼 있으면 짧게 "업데이트할까요?" 후 실행 중인 앱·서버 재시작. 화면 문구는 Mac 언어(한/영) |
| `scripts/engine-name.sh`, `.github/workflows/engine.yml` | 패치한 openkakao-cli를 Actions가 universal로 빌드해 릴리스 `engine`에 올림(이름 = `patches/openkakao-cli/TAG` + 패치 해시). 패치를 바꾸면 main 머지 후 자동 빌드 |
| `.github/workflows/install-test.yml` | GitHub Mac에서 Homebrew·Xcode·Command Line Tools를 지우고 `get.sh`로 처음부터 설치하는 시험(PR에서 설치 스크립트가 바뀌면 돎) |
| `.github/workflows/stats.yml`, `scripts/stats-collect.py`, `scripts/stats.sh` | 하루 한 번 방문·복제(14일만 보관됨)·유입·릴리스 다운로드 수를 `stats-data` 브랜치(`stats.json`, `STATS.md`)에 쌓음. 방문·복제는 비밀값 `TRAFFIC_TOKEN`(Administration: Read) 필요. `stats.sh`로 보기. 설치·업데이트·제거 횟수는 install.sh·uninstall.sh가 릴리스 `stats`의 빈 파일(`install`·`update`·`uninstall`)을 받아 셈(CI·`OMM_NO_STATS=1`이면 안 셈). 앱은 아무것도 보내지 않음 |
| `.github/ISSUE_TEMPLATE/` | 문제 제보·제안 이슈 양식. 앱 설정 → 문의가 이 양식을 엶(문제 제보는 `env`에 환경 자동 입력) |
| `tests/ui/*.mjs` | 헤드리스 Chrome으로 화면을 실제처럼 조작하는 시험 |
| `docs/` | 구조(ARCHITECTURE.md), 개발·시험·주의점(DEVELOPMENT.md) |

실행 중 데이터: `~/.cache/oh-my-message/`(token, settings.json, rooms.json, kakao-chat-ids.json, last.json, refused-ext.json, kakao-window-positions.json, web.log, uploads/, park-windows, ax-busy). 설정 키: `keep_windows`(본 방 창을 열어 두고 앱을 떠날 때 닫음, 기본 꺼짐), `theme`, `opacity`, `ig_media`, `profile_name`, `profile_plan`, `onboarded`, `hide_kakao`. 대화 내용은 디스크에 쓰지 않는다.

## 개발 루프

1. 서버는 `omm`, 화면은 `web/index.html`을 고친다.
2. `./omm selftest`를 돌린다(화면 JS·`igd.mjs` 문법 검사 포함). 새 사용자는 macOS 기본 Python 3.9로 돌므로 `/usr/bin/python3 omm selftest`도 통과해야 한다(3.9의 `time.monotonic()`은 프로세스 시작 때 0 근처).
3. 서버만 다시 띄운다: `pkill -TERM -f 'python.*omm serve'`(`omm serve`만 쓰면 이 문자열을 담은 다른 프로세스까지 잡힘) → 에이전트가 5초 안에 다시 띄움. 앱 창은 ⌘R.
4. 화면 시험: `tests/ui/*.mjs`(DEVELOPMENT.md 참고). 서버의 읽기·보내기 경로를 고쳤으면 `./omm demo`에서 `tests/ui/demo-chat.mjs`도 돌린다(데모는 `kakao_history` 등을 가짜로 바꿔 끼우므로 인자를 바꾸면 데모가 깨짐). 실제 전송 시험은 **나와의 채팅**에서만.

Swift를 고쳤을 때만 `APP_NAME=<이름> macos/build.sh`. 화면 앱은 언제든 다시 빌드해도 된다.

## 꼭 지킬 것

- **에이전트를 다시 빌드하면 권한이 풀린다**(ad-hoc 서명이 바뀜). 에이전트 소스는 꼭 필요할 때만 고치고, 고쳤다면 사용자에게 손쉬운 사용·전체 디스크 접근을 다시 켜야 한다고 먼저 알린다. 풀린 권한 정리: `tccutil reset Accessibility <번들 id>`.
- **실행 파일을 제자리 덮어쓰지 않는다.** `~/.local/bin/openkakao-cli`를 `cp`로 덮으면 macOS가 서명 불일치로 매번 강제 종료(-9)한다. 새 파일로 복사한 뒤 `mv`.
- 다른 사람이 있는 방으로 시험 전송하지 않는다(사용자가 방을 정해 준 경우만). 화면 작업과 스크린샷은 `./omm demo`(가짜 데이터)로 한다.
- 카톡 영어 UI와 한국어 UI를 둘 다 지원한다(openkakao는 한국어 라벨, 영어 라벨은 패치). 사용자의 카톡 언어를 바꾸지 않는다.
- 화면 문구는 영어 원문 + 한국어 사전(`web/index.html`의 `KO`, 디자인별 `THEMES_KO`). 새 문구를 넣으면 사전에도 넣는다. 디자인별 한국어는 실제 앱의 한국어 리소스 문구를 쓴다.
- 인스타 사진·동영상은 비공식 업로드 흐름이라 계정 보안 확인 위험이 있다. 기본값은 꺼짐을 유지하고, 켤 때 위험 설명과 동의를 거친다.

## 알려진 한계

- 처음 여는 카톡 방은 약 4초(검색으로 찾아 엶). 열려 있는 방은 0.4초.
- 받은 사진은 `Photo`로만 보임(카톡이 접근성 정보로 이미지 내용을 주지 않음). 파일은 이름까지 보임.
- 카톡은 "모든 데스크톱에 표시"여야 방 열기·사진 전송이 데스크톱과 무관하게 된다(설정 패널에서 한 번에 지정).
- 카톡 창 숨기기(기본 켜짐, `park-windows` 파일): 카톡 창은 화면 오른쪽 아래 밖에 두고, 사용자가 카톡으로 가면 꺼내고 oh-my-message로 돌아오면 숨긴다(`kakao-axwatch`). 숨긴 채로 읽고 보낸다. 카톡 조작 중엔 `ax-busy` 파일을 둬서 도우미가 창을 꺼내지 않게 한다.
- 카톡 접근성 감시는 채팅창의 대화 목록에만 건다. 앱 전체에 값 변경·요소 생성 알림을 걸면 움직이는 이모티콘 하나로 카톡 응답이 10배 넘게 느려진다(DEVELOPMENT.md).
- 전체 화면 데스크톱(다른 앱 포함)에는 카톡 창이 없어 카톡 기능이 멈춘다. 화면 앱은 전체 화면을 막아 두었다.
- 같은 이름 방은 방 목록 순서(`pick`)로 구분한다. 목록 순서가 바뀐 직후엔 다른 쪽 방이 열릴 수 있지만, 보내기는 늘 화면에 보이는 그 창으로 간다.
- 카톡은 채팅창에 불러온 대화(처음 50여 줄)만 읽힌다. 방을 열 때 30개, 맨 위로 올리면 30개씩 더(200개까지): 카톡은 `kakao-axwatch scroll-up`이 그 창을 위로 올려 더 불러오게 한 뒤 읽음(200개 읽기 약 6초).
- 사용자가 카톡을 직접 쓰는 동안(`kakao-axwatch`의 `userInKakao`, 서버의 `front_app() == KAKAO_APP`)엔 새 창을 숨기지 않고, 15초 보조 확인을 건너뛰고, 읽기가 끝나도 앞 앱을 되돌리지 않는다(`KakaoBusy(restore="opened")`: 창이 새로 열린 조작만 되돌림).
- 카톡 채팅창은 화면에서 보는 방 하나만 열어 둔다: 방을 열면(`/history?focus=1`) 또는 홈·인스타로 가면(`/focus`) `kakao-axwatch close-others`가 나머지 채팅창을 닫음. 그래서 다시 여는 방은 약 4초. 설정 `keep_windows`를 켜면 방을 옮길 때는 닫지 않고 앱이 포커스를 잃을 때(`/leave`) 이 앱이 연 방만 닫음(다시 열기 0.1~1.8초). 포커스를 잃은 것만으로는 떠났는지 알 수 없어(이 앱이 방을 여느라 카톡이 잠깐 앞에 옴, Spotlight) `kakao_leave`가 0.3초마다 맨 앞 앱을 보고 판단함. 보고 있지 않은 방의 창이 바뀌면 읽지 않고 사이드바에 표시만 함(`unseen`).
- 서버가 SIGTERM으로 끝나고 15초 안에 다시 뜨지 않으면(에이전트 종료·제거) 숨긴 카톡 창을 화면 안으로 꺼낸다(`stop_children`이 띄워 두는 `kakao-axwatch unpark`).
- `keep_windows`가 켜져 있을 때 열어 둔(보고 있지 않은) 방의 카톡 알림을 누르면, 앱을 떠나며 그 창을 닫으므로 카톡에서 그 방을 다시 열어야 할 수 있다. 카톡의 포커스 창으로는 구분할 수 없다: 이전 대화를 읽으면(`scroll-up`) 카톡이 포커스를 다른 채팅창으로 옮긴다.
- `keep_windows`가 켜져 있을 때 Spotlight·Raycast 창을 30초 넘게 열어 두었다가 다른 앱으로 가면 열어 둔 창이 닫히지 않는다(`kakao_leave`가 30초까지만 확인). 다음에 앱을 떠날 때 닫힌다.
- 처음 여는 카톡 방은 새 창이 0.15초쯤 보인다(카톡이 새 창을 화면 안·맨 앞에 띄움). 닫힌 방을 다시 열 때도 보인다.
