# 개발·시험

## 처음 설정 (개발 Mac)

- 고친 openkakao-cli: `patches/openkakao-cli/*.patch`(0001~0007)를 openkakao-cli `v1.19.4`에 `git am`으로 적용 → `cargo build --release` → `~/.local/bin/openkakao-cli`로 **새 파일 복사 후 mv**(제자리 덮어쓰기 금지).
- `swiftc -O -swift-version 5 -o helpers/kakao-axwatch/kakao-axwatch helpers/kakao-axwatch/main.swift`
- `ln -sf "$PWD/omm" ~/.local/bin/omm`
- `APP_NAME=<이름> macos/build.sh` → 앱을 열면 에이전트가 뜨고 손쉬운 사용 권한을 묻는다. 전체 디스크 접근은 설정 패널의 버튼으로 연다.

## 점검

```sh
./omm selftest   # 순수 함수 점검 + 화면 JS(web/index.html)·igd.mjs 문법 검사
```

서버만 다시 띄우기: `pkill -TERM -f 'python.*omm serve'`(`omm serve`만 쓰면 이 문자열을 담은 다른 프로세스까지 잡힘)(에이전트가 5초 안에 다시 띄움, 자식 도우미도 같이 정리됨). 로그: `~/.cache/oh-my-message/web.log`.

## 화면 시험 (헤드리스 Chrome)

```sh
CH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
"$CH" --headless=new --disable-gpu --user-data-dir=/tmp/omm-chrome --remote-debugging-port=9333 about:blank &
TOKEN=$(cat ~/.cache/oh-my-message/token)
node tests/ui/sidebar-views.mjs http://127.0.0.1:8765/ /tmp
node tests/ui/demo-chat.mjs http://127.0.0.1:8766/            # `./omm demo`에서: 방 열기·새로 고침·빠른 방 옮기기·보내기(진짜 카톡·인스타는 건드리지 않음)
node tests/ui/connections.mjs http://127.0.0.1:8765/ /tmp   # 연결 현황: 항목별 확인 중 → 결과
node tests/ui/chat.mjs http://127.0.0.1:8765/ /tmp <사진> <동영상> <문서> "<나와의 채팅 이름>" "$TOKEN"
node tests/ui/instagram-media.mjs http://127.0.0.1:8765/ /tmp <png> <mov> "<인스타 시험 방 이름 일부>"
```

`chat.mjs`는 실제로 메시지를 보낸다. 나와의 채팅 이름만 넘길 것.

## 겪은 문제와 원인 (다시 겪지 않게)

| 증상 | 원인 | 해결 |
|---|---|---|
| 방이 안 열림 `menu_not_found` | 카톡이 영어 UI라 메뉴가 "Enter chatroom" | 패치에서 영어 라벨 추가 |
| 방 열기 13초, 가끔 메뉴 실패 | 영어 UI에서 검색 버튼("Search")을 못 찾아 방 335개를 전부 훑음 | 검색 버튼 영어 라벨 추가 → 2.6초 |
| 예전 대화만 보임 | 에이전트에 전체 디스크 접근이 없어 알림 감시가 죽고, 갱신 실패를 화면이 조용히 숨김 | 연결 현황에서 권한 확인, 갱신 실패 알림 |
| 전송 버튼 눌러도 안 보내짐 | 카톡 26.5는 AXPress를 무시, 영어 UI는 버튼 이름도 없음 | 입력창이 카톡의 입력 대상인지 확인한 뒤에만 pid로 Return |
| 사진·파일 선택 실패 | 영어 macOS 파일 창은 `sidebar`(소문자), 열 보기로 열림 | 소문자 지원, 목록 보기로 전환 |
| 같은 이름 파일 두 번째 전송 실패 | 지운 임시 사본이 파일 창 목록에 남아 선택 안 됨 | 10분 안 같은 이름은 `a (2).png` |
| 권한 켰는데 계속 권한 없음 | 앱을 다시 빌드해 ad-hoc 서명이 바뀜 | 권한은 잘 안 바뀌는 에이전트에 주는 구조로 분리 |
| openkakao가 매번 -9로 죽음 | 서명된 실행 파일을 제자리 덮어씀 | 새 파일 복사 후 mv |
| 인스타 사진·동영상 404 | instagram-cli가 쓰는 configure_photo/video를 인스타가 폐기 | 실험 기능으로 새 업로드 흐름(igmedia.mjs) |
| 앱 창이 안 끌림 | 웹뷰가 제목줄 영역까지 덮음 | 상단 빈 곳 mousedown → 앱이 창 이동 |
| 인스타가 옛날 대화만 보임 | instagram-cli `read`는 오래된 것부터 주는데(문서는 최신부터) 순서를 뒤집음 | 시각으로 직접 정렬 |
| 같은 이름 방이 안 열림 | openkakao는 창 제목(방 이름)으로만 방을 찾아서 같은 이름이면 멈춤(잘못 보내지 않게) | 방 목록에서 위에서 몇 번째인지(`pick`)로 구분. 같은 이름 창을 닫고 `ax-read --pick N`으로 그 방 창 하나만 열어 둔 뒤 읽기·보내기는 그 창을 씀(`--pick`을 보내기에 쓰면 매번 Touch ID) |
| 오른쪽 아래에 메뉴가 잠깐 뜸 | 방을 우클릭 메뉴("Enter chatroom")로 열었고, 메뉴는 창을 숨겨도 화면에 그려짐 | 패치 0004: 행 선택 + 카톡 pid로 Return(방 목록이 카톡의 포커스일 때만), 안 되면 메뉴 |
| 처음 여는 방 창이 0.15초쯤 보임 | 카톡은 새 창을 화면 안에 맞춰 열고 모든 창 맨 앞에 띄움. 앱을 가려도(⌘H) 새 창이 뜨면 스스로 다시 보임 | 생기자마자 화면 밖으로. 보는 방 말고는 창을 닫으므로 다시 여는 방은 또 잠깐 보임 |
| 방이 갑자기 전부 안 열림 | 카톡 메인 창이 최소화됨 | 숨기기 켜짐이면 최소화를 풀고 화면 밖에 둠, 꺼짐이면 안내 |
| 연결 현황이 `Checking…`에서 수십 초 멈춤 | openkakao doctor가 카톡 조작 잠금을 기다리고, 혼자서도 15초 넘게 걸림(방 목록·검색창·REST까지 점검) | 패널은 doctor 없이 직접 확인(pgrep, AXIsProcessTrusted, 알림 DB 열기, spaces plist)해 0.2초. 항목은 처음부터 모두 보이고 묶음별로 결과가 바뀜 |
| 카톡으로 가도 창이 안 보이거나, 원래 앱으로 튕기거나, 카톡에서 연 방이 사라짐 | ① 카톡이 앞에 온 순간 `ax-busy`가 있으면 창을 꺼내지 않고 다시 시도도 안 함 ② 읽는 중에 카톡이 앞에 오면 끝날 때 무조건 원래 앱으로 되돌림 ③ `ax-busy` 동안 생긴 창은 사용자가 연 것도 숨김 | ① `ax-busy`가 사라질 때까지 기다렸다 꺼냄(`unparkWhenFree`), 사용자가 카톡에 있으면 `ax-busy`를 바로 지움 ② 창이 새로 열린 조작만 되돌림(도우미가 `opened` 줄로 알림) ③ 사용자가 카톡을 쓰는 중(`userInKakao`)엔 숨기지 않음. 15초 보조 확인도 그동안 건너뜀 |
| 읽을 때마다 0.15초씩 더 걸림 | 카톡 조작마다 메인 창 확인(`show-main`)을 새 프로세스로 실행 | 30초에 한 번만 확인. 그사이 메인 창이 닫혀 방 열기가 실패하면 그때 확인하고 한 번 더 시도 |
| 빈 방이 오류로 뜸 | ax-read가 메시지가 없으면 '안 열림'과 같은 오류를 냄 | 그 제목 창이 열려 있으면 빈 대화로 보여 줌 |
| 방을 옮길 때마다 카톡 창이 뜸 | 방마다 카톡 채팅창이 있어야 읽고 보낼 수 있음 | 창을 화면 밖에 숨기고, 사용자가 카톡으로 가면 원래 자리로 꺼냄. 앱이 조작하느라 카톡이 앞에 온 건 무시 |
| 카톡 읽기가 점점 느려져 0.4초 → 6초 | 감시 도우미가 앱 전체의 값 변경·요소 생성 알림을 받았는데, 움직이는 이모티콘 하나가 초당 2번 값 변경을 냄. 알림마다 되묻고 '변경'으로 보고해 다시 읽기가 계속 돎 | 채팅창마다 대화 목록의 줄 수 변화(`AXRowCountChanged`)만 감시. 앱 전체에 건 줄 수 변화는 오지 않음 |
| 단톡방 메시지가 보낸 사람 이름의 개인톡으로 뜸, 같은 사람 방이 여러 개 생김 | 카톡 알림 제목은 1:1이면 방 이름, 단톡방이면 보낸 사람 | 알림의 방 번호(`chat_id`)로 방을 찾음. 처음 보는 번호는 방 목록 위쪽 8줄(`ax-chats --limit`, 패치 0005)에서 미리보기가 같은 방을 찾아 기억(`kakao-chat-ids.json`) |
| 인스타 보낸 사람이 `User_123…` | instagram-cli `read`는 매번 새로 떠서 사용자 이름표가 비어 있음 | 상주 도우미 `igd.mjs`가 로그인한 클라이언트를 들고 받은편지함 사용자 정보로 이름을 채움. 읽기도 3.3초 → 0.5초 |
| 숨긴 상태로 방 목록 읽기 실패(예산 초과) | 위의 감시 도우미 폭주로 카톡 응답이 느렸던 것 | 이제 숨긴 채로 읽음. 메인 창을 꺼내지 않음 |
| 카톡 기능이 갑자기 전부 안 됨 | 사용자가 카톡 창을 모두 닫음(메인 창 없음) | 숨기기 중이면 카톡 조작 전에 Window → Chats로 메인 창을 다시 띄워 숨김(`kakao-axwatch show-main`) |
| 앱을 전체 화면으로 쓰면 카톡이 안 됨 | 전체 화면은 별도 데스크톱이라 "모든 데스크톱" 창도 없음 | 초록 버튼을 전체 화면 대신 최대화로 |
