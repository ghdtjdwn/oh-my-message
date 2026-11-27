<p align="center"><a href="README.md">English</a> · <b>한국어</b></p>

# oh-my-message

**카카오톡**과 **인스타그램 DM**을 AI 앱처럼 보이는 macOS 창에서 읽고 답합니다. 디자인은 Claude Code, Claude, ChatGPT 세 가지입니다. 언뜻 보면 AI와 일하는 화면이지만, 실제로는 내 메신저입니다.

![Claude Code 디자인으로 카카오톡 단톡방을 연 화면](docs/images/hero-ko.png)

> [!WARNING]
> oh-my-message는 개인이 만든 비공식 프로젝트입니다. 카카오, Meta(인스타그램), Anthropic, OpenAI와 관계가 없고 이들의 보증을 받지 않았습니다.
> - **카카오톡:** macOS 손쉬운 사용 기능으로 공식 카카오톡 앱을 조작합니다.
> - **인스타그램:** DM은 [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli)를 통해 비공식 API를 씁니다. 인스타그램이 계정 인증을 요청할 수 있습니다.
>
> 회사 규정과 각 서비스 약관을 지키세요. 사용에 따른 책임은 사용자에게 있습니다.

## 무엇이 다른가요

비슷한 도구는 누가 다가오면 창을 숨기거나, 메신저를 터미널에서 쓰게 합니다. oh-my-message는 메신저는 그대로 쓰고 겉모습만 바꿉니다.

- **내 계정 그대로, 카카오톡 추가 로그인 없음.** 이미 로그인한 카카오톡 앱을 그대로 씁니다. 프로토콜을 다시 구현하거나 데이터베이스를 복호화하지 않습니다.
- **메신저 두 개를 한 창에서.** 카카오톡 채팅과 인스타그램 DM이 한 사이드바에 함께 있습니다.
- **보기만 하는 게 아니라 진짜 메신저.** 새 메시지가 바로 뜨고, 글·사진·동영상·모든 파일을 미리보기로 확인한 뒤 보낼 수 있습니다.
- **디자인 세 가지, 언어 두 가지.** Claude Code·Claude·ChatGPT 디자인은 Mac의 밝게/어둡게 설정을 따릅니다. 슬라이더 하나로 창을 투명하게 할 수도 있습니다. 화면은 영어와 한국어를 지원하며, 한국어 문구는 각 앱의 실제 한국어 UI와 같습니다.
- **Mac 밖으로 나가는 것 없음.** 서버는 `127.0.0.1`에서만 열리고, 메시지 내용은 디스크에 저장하지 않습니다.

| Claude 디자인(밝게) | ChatGPT 디자인(밝게) |
|---|---|
| ![인스타그램 DM을 연 Claude 디자인](docs/images/look-claude-ko.png) | ![카카오톡 채팅을 연 ChatGPT 디자인](docs/images/look-chatgpt-ko.png) |

스크린샷의 대화는 내장 데모 모드의 가짜 데이터입니다.

## 필요한 것

- macOS 13 이상
- 로그인한 [Mac용 카카오톡](https://apps.apple.com/app/id869223134). 영어 UI와 한국어 UI 모두 됩니다.
- [Homebrew](https://brew.sh)와 Xcode Command Line Tools(`xcode-select --install`)
- 인스타그램 계정(선택)

oh-my-message는 소스에서 빌드합니다. 설치 스크립트가 다음을 빌드하며, 처음에는 몇 분 걸립니다.
- 패치한 [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli): Rust로 빌드하고, Rust가 없으면 Homebrew로 설치합니다.
- 작은 macOS 앱 두 개: Swift로 빌드합니다.

## 설치

```sh
git clone https://github.com/ghdtjdwn/oh-my-message.git
cd oh-my-message
./scripts/install.sh
```

스크립트는 이렇게 진행됩니다.
1. 빠진 도구를 확인합니다.
2. 모두 빌드합니다.
3. `omm` 명령을 `~/.local/bin`에 연결합니다.
4. `~/Applications`의 앱을 엽니다.

앱이 이 폴더에서 실행되므로 폴더를 지우지 마세요.

## 처음 실행

짧은 튜토리얼이 한 번 나오며, 단계마다 상태를 실시간으로 확인합니다. 첫 화면에서 English와 한국어 중 고를 수 있습니다.

![첫 실행 튜토리얼](docs/images/tutorial-ko.png)

1. **권한.** 아래 두 권한을 **oh-my-message Agent**에 켭니다. 에이전트는 권한을 맡아 두는 백그라운드 도우미라서, 앱을 업데이트해도 권한이 풀리지 않습니다.
   - **손쉬운 사용**(시스템 설정 → 개인정보 보호 및 보안 → 손쉬운 사용): 카카오톡 앱의 메시지를 읽고 보냅니다.
   - **전체 디스크 접근**(시스템 설정 → 개인정보 보호 및 보안 → 전체 디스크 접근): 카카오톡 알림을 보고 새 메시지를 바로 보여 줍니다.
   - 튜토리얼이 두 설정 화면을 열어 주고, 에이전트를 끌어다 넣을 Finder 창도 띄워 줍니다.
2. **카카오톡.** 카카오톡이 실행 중이고 로그인돼 있는지 확인합니다. "모든 데스크톱에 표시"도 여기서 설정할 수 있습니다. 이때 Dock이 한 번 다시 시작됩니다. 카카오톡 창 숨기기는 기본으로 켜져 있습니다.
3. **인스타그램(선택).** 사용자 이름과 비밀번호로 로그인합니다. 요청하면 2단계 인증 코드도 넣습니다. 비밀번호는 instagram-cli에 한 번 전달되며, oh-my-message는 저장하지 않습니다.
4. **디자인.** Claude Code, Claude, ChatGPT 중에서 고릅니다.

튜토리얼은 언제든 **설정 → 튜토리얼**에서 다시 볼 수 있습니다.

## 사용법

- **사이드바.** 인스타그램 DM이 먼저, 그 아래에 카카오톡 채팅이 나옵니다. Claude Code 디자인에서는 **검색**을 누르면 카카오톡만, **아티팩트**를 누르면 인스타그램만 보입니다. 다른 디자인에서는 같은 두 버튼이 그 디자인의 이름으로 바뀝니다.
- **보내기.** <kbd>Return</kbd>으로 보내고 <kbd>Shift</kbd>+<kbd>Return</kbd>으로 줄을 바꿉니다. 끌어 놓기, 붙여넣기, **+**로 사진·동영상·파일을 첨부하며, 보내기 전에 미리보기가 나옵니다.
- **설정**(오른쪽 위). 연결 상태와 고치는 버튼, 디자인, 언어, 프로필 이름, 카카오톡 창 숨기기, 실험 기능이 있습니다. 바로 옆 슬라이더로 창 투명도를 조절합니다.
- **카카오톡을 직접 쓰고 싶을 때.** Dock에서 카카오톡을 누르거나 <kbd>⌘</kbd><kbd>Tab</kbd>으로 가세요. 카카오톡 창이 원래 자리로 돌아왔다가, oh-my-message로 돌아오면 다시 숨습니다.
- <kbd>⌘</kbd><kbd>\</kbd>로 사이드바를 접습니다. 위쪽 막대를 끌어 창을 옮기고, 두 번 누르면 최대화합니다.
- **인스타그램 사진·동영상 전송**은 설정에서 따로 켜는 실험 기능입니다. instagram-cli가 쓰던 업로드 주소를 인스타그램이 없애서, 새 비공식 방식으로 보냅니다. 켜기 전에 위험을 설명하고 동의를 받습니다.

## 동작 방식

```
oh-my-message.app (WKWebView) ──127.0.0.1:8765──▶ omm serve  (oh-my-message Agent가 띄우고 지킴)
                                                   ├─ 카카오톡: 패치한 openkakao-cli ─▶ 손쉬운 사용으로 카카오톡 앱 조작
                                                   │            kakao-axwatch: 열린 채팅창의 새 메시지 감시
                                                   │            알림 센터: 다른 방의 새 메시지
                                                   └─ 인스타그램: igd.mjs, 로그인한 instagram-cli 클라이언트를 계속 띄워 둠
```

하는 일:
- 카카오톡 앱 화면에서 대화를 읽고, 카카오톡 창에 직접 입력해서 보냅니다. oh-my-message를 쓰는 동안 카카오톡 창은 화면 밖에 둡니다.
- 알림 센터의 카카오톡 알림으로 어느 방에 새 메시지가 왔는지 압니다.
- 인스타그램은 instagram-cli 세션 하나를 열어 두고 씁니다.

하지 않는 일:
- 카카오톡 서버에 로그인하거나, 프로토콜을 다시 구현하거나, 데이터베이스를 복호화하지 않습니다.
- 메시지 내용을 디스크에 저장하지 않습니다. `~/.cache/oh-my-message`에는 방 목록과 알림의 방 번호만 저장합니다.
- 카카오톡과 인스타그램 말고 다른 곳으로 아무것도 보내지 않습니다.

자세한 구조: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

## 문제 해결

- **권한을 켰는데 계속 없다고 나와요.** **oh-my-message Agent**에 켰는지 확인하세요. 앱이나 터미널에 켜면 안 됩니다. 에이전트를 다시 빌드했다면 macOS가 새 앱으로 봅니다. 목록에서 − 버튼으로 지운 뒤 다시 넣으세요.
- **창을 전체 화면으로 하면 카카오톡이 안 돼요.** 전체 화면 창은 별도 데스크톱이 되는데, 그곳에는 카카오톡 창이 없습니다. 그래서 초록 버튼은 전체 화면 대신 최대화로 동작합니다.
- **카카오톡 창이 잠깐 보였다 사라져요.** 어떤 방을 처음 열 때 카카오톡이 새 창을 잠깐 띄웠다가 화면 밖으로 옮겨집니다. 한 번 연 방은 다시 뜨지 않습니다.
- **이름이 같은 방이 두 개예요.** 목록에 따로 나오고, 단톡방은 인원 수가 붙습니다. 원하는 방을 고르면 그 방의 창만 열어 둡니다.
- **인스타그램이 계정 인증을 요청해요.** 인스타그램 앱에서 인증한 뒤 설정에서 다시 로그인하세요.

## 업데이트와 제거

```sh
git pull && ./scripts/install.sh     # 업데이트
./scripts/uninstall.sh               # 앱, omm 명령, 설정, 캐시 제거
```

## 개발

`./omm demo`를 실행하면 가짜 대화로 채운 서버가 8766 포트에 뜹니다. 화면 작업이나 스크린샷(`scripts/readme-shots.sh`)에 씁니다. 점검은 `./omm selftest`로 하고, 화면 시험은 [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)를 보세요.

## 만든 바탕

- [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli)(MIT): 카카오톡을 조작합니다. `patches/openkakao-cli`의 패치를 적용해 빌드합니다.
- [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli)(MIT): 인스타그램 로그인과 클라이언트를 맡습니다.
- 실험 기능인 인스타그램 사진·동영상 업로드는 [instagrapi](https://github.com/subzeroid/instagrapi)가 정리한 방식을 따릅니다.

카카오톡은 Kakao Corp., 인스타그램은 Meta Platforms, Inc., Claude와 Claude Code는 Anthropic, PBC, ChatGPT는 OpenAI의 상표입니다. 여기서는 oh-my-message가 함께 쓰거나 본뜬 대상을 설명하려고 이름만 씁니다.

## 라이선스

[MIT](LICENSE)
