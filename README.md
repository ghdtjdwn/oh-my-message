<p align="center"><b>한국어</b> · <a href="README.en.md">English</a></p>

<p align="center"><img src="docs/images/icon.png" width="96" alt="oh-my-message 아이콘"></p>
<h1 align="center">oh-my-message</h1>

<p align="center">카카오톡과 인스타그램 DM을 <b>AI 앱처럼 보이는 창</b>에서 쓰는 macOS 앱<br>
Claude Code · Claude · ChatGPT 세 가지 디자인 · 영어/한국어</p>

<p align="center"><img src="docs/images/hero-ko.png" alt="Claude Code 디자인으로 카카오톡 단톡방을 연 화면" width="860"></p>

> [!WARNING]
> 개인이 만든 비공식 프로젝트입니다. 카카오, Meta(인스타그램), Anthropic, OpenAI와 관계가 없고 이들의 보증을 받지 않았습니다.
> - **카카오톡:** macOS 손쉬운 사용 기능으로 공식 카카오톡 앱을 조작합니다.
> - **인스타그램:** DM은 [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli)를 통해 비공식 API를 쓰므로, 인스타그램이 계정 인증을 요청할 수 있습니다.
>
> 회사 규정과 각 서비스 약관을 지키세요. 사용에 따른 책임은 사용자에게 있습니다.

**설치:** 카카오톡에 로그인한 Mac에서 터미널을 열고 한 줄 붙여 넣기. 무료이고, 바꿀 내용을 먼저 보여 준 뒤 물어보고 설치합니다.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
```

macOS 13 이상 · 자세한 안내는 [설치](#1-설치-명령-한-줄) · [English](README.en.md)

## 왜 만들었나요

회사에서 카톡이나 DM 하나 확인하려고 메신저 창을 열면, 노란 말풍선이 화면 가득 뜹니다. 누가 지나가면 괜히 창을 내리게 되죠. 반대로 Claude나 ChatGPT 창은 하루 종일 띄워 둬도 아무도 신경 쓰지 않습니다.

그래서 **메신저는 그대로 쓰고, 겉모습만 AI 앱으로** 바꿨습니다.

- **진짜로 대화합니다.** 창을 숨기기만 하는 "보스 키" 앱과 다르게, 메시지가 실시간으로 오고 바로 답할 수 있습니다.
- **카톡과 인스타가 한 창에.** 메신저 두 개를 오가지 않아도 됩니다.
- **새로 로그인할 필요 없음.** 지금 로그인돼 있는 카카오톡 앱을 그대로 씁니다.
- **내 Mac 밖으로 나가지 않음.** 서버는 `127.0.0.1`에서만 열리고, 대화 내용은 디스크에 저장하지 않습니다.

## 어떻게 쓰나요

### 1. 설치 (명령 한 줄)

1. Mac용 카카오톡을 켜고 로그인해 둡니다.
2. **터미널**을 엽니다(Spotlight에서 `터미널` 검색, 또는 응용 프로그램 → 유틸리티 → 터미널).
3. 아래 한 줄을 붙여 넣고 <kbd>Return</kbd>을 누릅니다.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
```

1~3분 뒤 앱이 저절로 열립니다. 그다음은 앱 안내를 따라가면 됩니다.

- **필요한 도구가 없으면 물어보고 설치합니다.** Apple의 무료 개발 도구(Xcode Command Line Tools)가 없으면 설치하느라 5~10분 더 걸리고, Mac 암호를 한 번 묻습니다. 암호는 화면에 보이지 않으니 입력하고 <kbd>Return</kbd>을 누르세요.
- **인스타그램을 쓸지 묻습니다.** 인스타그램 DM에는 [Homebrew](https://brew.sh)가 필요합니다. 없으면 설치할지 물어봅니다(`y`면 약 5분). 카카오톡만 쓰면 <kbd>Return</kbd>으로 건너뛰세요.
- **"확인되지 않은 개발자" 경고는 나오지 않습니다.** 앱을 받아 오는 대신 내 Mac에서 직접 만들기 때문입니다. 이 프로젝트는 Apple 공증을 받지 않았습니다.
- 앱은 `~/.oh-my-message` 폴더에서 실행됩니다. 이 폴더는 지우지 마세요.

#### 설치 전에 알아 둘 것

설치 명령은 바꿀 내용을 먼저 보여 주고 **물어본 뒤에** 설치합니다. 언제든 `n`으로 멈출 수 있습니다.

**묻고 나서 하는 일**

| 언제 | 하는 일 |
|---|---|
| Apple 개발 도구가 없을 때 | Xcode Command Line Tools(무료)를 Apple에서 받아 설치합니다. 5~10분, Mac 암호 필요. |
| 설치를 시작할 때 | 아래 "이 Mac에 생기는 것"을 만듭니다. |
| Homebrew가 없을 때 | 인스타그램용으로 [Homebrew](https://brew.sh)를 설치할지 묻습니다. 기본은 건너뛰기. |

**이 Mac에 생기는 것** (지우기: `~/.oh-my-message/scripts/uninstall.sh`)

| 무엇 | 어디 |
|---|---|
| 이 저장소 (앱이 여기서 실행됨) | `~/.oh-my-message` |
| 카카오톡 엔진: 패치한 [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli). 이 저장소의 패치로 GitHub Actions가 빌드한 [파일](https://github.com/ghdtjdwn/oh-my-message/releases/tag/engine)을 받음 | `~/.local/bin/openkakao-cli` |
| `omm` 명령 | `~/.local/bin/omm` |
| 앱 | `~/Applications/oh-my-message.app` |
| 에이전트 (권한을 받는 백그라운드 앱) | `~/Library/Application Support/oh-my-message/` |
| 설정과 캐시 (대화 내용은 없음) | `~/.cache/oh-my-message/` |
| 인스타그램을 고른 경우: instagram-cli | Homebrew |

**앱을 쓰는 동안 저절로 일어나는 일**

| 일어나는 일 | 알아 둘 점 |
|---|---|
| 앱을 열면 에이전트가 이 Mac 안에서만 열리는 서버(`127.0.0.1:8765`)를 띄웁니다. | 앱을 닫아도 계속 돌고, 로그아웃·재시동하면 꺼집니다. 로그인할 때 저절로 켜지지 않습니다. 끄려면 `pkill -f "oh-my-message Agent"`. |
| 카카오톡 창을 화면 밖에 숨기고, 손쉬운 사용으로 대화를 읽고 보냅니다. | 카카오톡으로 직접 가면 창이 돌아오고, 돌아오면 다시 숨습니다. 설정에서 끌 수 있습니다. |
| 지금 보는 방 말고 열려 있던 카카오톡 **채팅창을 닫습니다**. | 카카오톡 메인 창은 그대로입니다. |
| 방을 열면 카카오톡·인스타그램에서도 **읽음**으로 표시됩니다. | 실제 앱에서 방을 연 것과 같습니다. |
| 새 메시지가 온 방을 알려고 macOS 알림 센터 기록을 읽습니다. | 그래서 전체 디스크 접근 권한이 필요합니다. |
| 대화 내용은 디스크에 저장하지 않고, 카카오톡·인스타그램 말고 다른 곳으로 보내지 않습니다. | 방 목록과 알림의 방 번호만 `~/.cache/oh-my-message`에 둡니다. |
| 설치·업데이트·제거할 때 GitHub에서 빈 파일을 하나 받습니다. | 몇 번 설치됐는지 세려는 것입니다(GitHub가 다운로드 수만 셈). 보내는 정보는 없고, 앱은 쓰는 동안 아무것도 보내지 않습니다. 끄려면 `OMM_NO_STATS=1`. |

권한(손쉬운 사용·전체 디스크 접근)은 설치가 바꾸지 않습니다. 앱을 처음 열 때 안내를 따라 직접 켭니다.

<details>
<summary>직접 받아 설치하기</summary>

원하는 폴더에 받아 설치해도 됩니다. 설치 스크립트는 같은 안내를 보여 주고 묻습니다.

```sh
git clone https://github.com/ghdtjdwn/oh-my-message.git
cd oh-my-message
./scripts/install.sh
```

환경 변수: `OMM_BUILD_ENGINE=1`(엔진을 받지 않고 Rust로 직접 빌드), `OMM_INSTAGRAM=1`(Homebrew가 없으면 묻지 않고 설치), `OMM_SKIP_INSTAGRAM=1`(인스타그램 건너뛰기), `OMM_YES=1`(묻지 않고 설치), `OMM_NO_STATS=1`(설치 횟수 세기 끄기).
</details>

### 2. 처음 실행: 1분짜리 안내

<img src="docs/images/tutorial-ko.png" alt="첫 실행 튜토리얼" width="860">

처음 한 번만 안내가 나오고, 단계마다 상태를 실시간으로 확인합니다. 첫 화면에서 English와 한국어 중 고를 수 있습니다.

| 단계 | 하는 일 |
|---|---|
| **권한** | **oh-my-message Agent**에 두 권한을 켭니다. 손쉬운 사용으로 카톡 메시지를 읽고 보내고, 전체 디스크 접근으로 새 메시지 알림을 봅니다. 시스템 설정 화면과 에이전트를 끌어다 넣을 Finder 창을 열어 줍니다. |
| **카카오톡** | 카카오톡이 켜져 있고 로그인돼 있는지 확인합니다. "모든 데스크톱에 표시"도 버튼 하나로 켭니다. |
| **인스타그램** (선택) | 사용자 이름과 비밀번호로 로그인합니다. 인스타그램이 요구하면 인증 앱·문자·백업 코드나 이메일 보안 코드도 그 자리에서 입력합니다. 비밀번호는 저장하지 않습니다. |
| **디자인** | Claude Code, Claude, ChatGPT 중에서 고릅니다. |

나중에 **설정 → 튜토리얼**에서 다시 볼 수 있습니다.

### 3. 디자인 고르기

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/images/hero-ko.png" alt="Claude Code 디자인"><br><b>Claude Code</b><br><sub>코딩 앱처럼</sub></td>
    <td width="33%" align="center"><img src="docs/images/look-claude-ko.png" alt="Claude 디자인"><br><b>Claude</b><br><sub>따뜻한 색, 세리프 글꼴</sub></td>
    <td width="33%" align="center"><img src="docs/images/look-chatgpt-ko.png" alt="ChatGPT 디자인"><br><b>ChatGPT</b><br><sub>깔끔하고 단정하게</sub></td>
  </tr>
</table>

세 디자인 모두 Mac의 밝게/어둡게 설정을 따릅니다. 한국어로 바꾸면 각 앱의 실제 한국어 문구(예: "새 채팅", "무엇이든 물어보세요")가 그대로 나옵니다.

### 4. 대화하기

- **방 고르기.** 사이드바에 인스타그램 DM, 그 아래 카카오톡 채팅이 있습니다. Claude Code 디자인에서는 **검색**을 누르면 카톡만, **아티팩트**를 누르면 인스타만 보입니다.
- **보내기.** <kbd>Return</kbd>으로 보내고 <kbd>Shift</kbd>+<kbd>Return</kbd>으로 줄을 바꿉니다.
- **파일 보내기.** 사진·동영상·파일을 끌어 놓거나 붙여넣거나 **+**로 고르면, 미리보기를 보고 보낼 수 있습니다.
- **카톡을 직접 쓰고 싶을 때.** Dock에서 카카오톡을 누르세요. 숨겨 둔 카톡 창이 원래 자리로 돌아왔다가, 여기로 돌아오면 다시 숨습니다. 카카오톡을 쓰는 동안에는 oh-my-message가 카톡 창을 숨기거나 다시 열지 않습니다.
- **창 다루기.** <kbd>⌘</kbd><kbd>\</kbd>로 사이드바를 접고, 위쪽 막대를 끌어 창을 옮깁니다. 오른쪽 위 슬라이더로 창을 투명하게 만들 수 있습니다.
- **새로 고침.** 대화는 새 메시지가 오면 저절로 바뀌고, 읽는 동안 대화 아래에 디자인별 '답변 생성 중' 표시가 나옵니다. 대화 맨 아래 ↻ 옆에 마지막으로 확인한 시각이 보이고, 직접 맞추려면 ↻를 누르세요. 다 읽으면 체크로 바뀝니다.
- **글자 크기.** <kbd>⌘</kbd><kbd>+</kbd>로 크게, <kbd>⌘</kbd><kbd>-</kbd>로 작게, <kbd>⌘</kbd><kbd>0</kbd>으로 기본 크기. 다음에 열어도 유지됩니다.

### 5. 설정

<img src="docs/images/settings-ko.png" alt="설정 패널" width="860">

오른쪽 위 버튼을 누르면 설정 패널이 열립니다.
- **연결:** 카카오톡, 권한, 인스타그램 상태를 한눈에 보여 주고, 문제가 있으면 그 자리에서 고치는 버튼이 나옵니다.
- **그 밖의 설정:** 디자인, 언어, 프로필 이름, 카카오톡 창 숨기기를 바꿀 수 있습니다.
- **방을 열어 둬서 빠르게 옮기기:** 기본은 꺼짐입니다. 다른 방으로 옮기면 카카오톡 채팅창을 바로 닫아서, 다시 열 때 4초쯤 걸립니다. 켜면 한 번 본 방을 숨긴 채로 열어 둬서 0.5초 안에 다시 열리고, oh-my-message를 떠날 때 지금 보는 방 말고는 닫습니다. 방이 열려 있는 동안 그 방에 온 메시지는 카카오톡이 읽은 것으로 처리할 수 있습니다.
- **실험 기능:** 인스타그램 사진·동영상 전송은 실험 기능이라 따로 켭니다. 켜기 전에 위험을 설명하고 동의를 받습니다.
- **문의:** **문제 제보**와 **제안·질문** 버튼이 GitHub 이슈 양식을 엽니다. 문제 제보에는 macOS·카카오톡 버전이 자동으로 채워집니다.

## 필요한 것

- macOS 13 이상 (Apple 실리콘, Intel 모두)
- 로그인한 [Mac용 카카오톡](https://apps.apple.com/app/id869223134). 영어 UI와 한국어 UI 모두 됩니다.
- Xcode Command Line Tools (없으면 설치 명령이 설치합니다)
- 인스타그램을 쓰려면: [Homebrew](https://brew.sh)(없으면 설치 명령이 물어보고 설치합니다)와 인스타그램 계정 (선택)

돈이 드는 것은 없습니다.

## 동작 방식

```
oh-my-message.app (WKWebView) ──127.0.0.1:8765──▶ omm serve  (oh-my-message Agent가 띄우고 지킴)
                                                   ├─ 카카오톡: 패치한 openkakao-cli ─▶ 손쉬운 사용으로 카카오톡 앱 조작
                                                   │            kakao-axwatch: 열린 채팅창의 새 메시지 감시
                                                   │            알림 센터: 다른 방의 새 메시지
                                                   └─ 인스타그램: igd.mjs, 로그인한 instagram-cli 클라이언트를 계속 띄워 둠
```

| 하는 일 | 하지 않는 일 |
|---|---|
| 카카오톡 앱 화면에서 대화를 읽고, 카톡 창에 직접 입력해서 보냅니다. 쓰는 동안 카톡 창은 화면 밖에 둡니다. | 카카오톡 서버에 로그인하거나, 프로토콜을 다시 구현하거나, 데이터베이스를 복호화하지 않습니다. |
| 알림 센터의 카톡 알림으로 어느 방에 새 메시지가 왔는지 압니다. | 메시지 내용을 디스크에 저장하지 않습니다(방 목록과 알림 방 번호만 `~/.cache/oh-my-message`에 둡니다). |
| 인스타그램은 instagram-cli 세션 하나를 열어 두고 씁니다. | 카카오톡과 인스타그램 말고 다른 곳으로 아무것도 보내지 않습니다. |

더 자세한 구조는 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)에 있습니다.

## 문제 해결

<details>
<summary><b>권한을 켰는데 계속 없다고 나와요</b></summary>

**oh-my-message Agent**에 켰는지 확인하세요. 앱이나 터미널에 켜면 안 됩니다. 에이전트를 다시 빌드했다면 macOS는 새 앱으로 봅니다. 목록에서 − 버튼으로 지운 뒤 다시 넣으세요.
</details>

<details>
<summary><b>창을 전체 화면으로 하면 카카오톡이 안 돼요</b></summary>

전체 화면 창은 별도 데스크톱이 되는데, 그곳에는 카카오톡 창이 없습니다. 그래서 초록 버튼은 전체 화면 대신 최대화로 동작합니다.
</details>

<details>
<summary><b>카카오톡 창이 잠깐 보였다 사라져요</b></summary>

방을 열 때 카카오톡이 새 창을 잠깐 띄운 뒤 화면 밖으로 옮겨집니다. 카톡 채팅창은 지금 보는 방 하나만 열어 두고, 다른 방으로 옮기거나 홈·인스타그램으로 가면 바로 닫습니다. 그래서 전에 본 방도 다시 열 때 창이 잠깐 보이고 약 4초 걸립니다. 설정의 **방을 열어 둬서 빠르게 옮기기**를 켜면 본 방은 열어 두므로 다시 열 때 창이 뜨지 않고 빠릅니다.
</details>

<details>
<summary><b>이름이 같은 방이 두 개예요</b></summary>

목록에 따로 나오고, 단톡방에는 인원 수가 붙습니다. 원하는 방을 고르면 그 방의 창만 열어 둡니다.
</details>

<details>
<summary><b>인스타그램이 계정 인증을 요청해요</b></summary>

인스타그램 앱에서 인증한 뒤 설정에서 다시 로그인하세요.
</details>

<details>
<summary><b>"입력창에 보내지 않은 글이 있어 보내지 않았습니다"라고 나와요</b></summary>

카카오톡의 그 방 입력창에 쓰다 만 글이 남아 있으면, 그 글을 덮어쓰지 않으려고 보내기를 멈춥니다. 오류 옆 **여기로 옮기고 보내기**를 누르면 남은 글을 oh-my-message 입력창으로 옮기고 메시지를 보냅니다. 카카오톡에서 직접 지우거나 보낸 뒤 **다시 시도**해도 됩니다.
</details>

<details>
<summary><b>오류가 떴어요</b></summary>

오류는 카드로 보입니다. 빨간 굵은 줄이 무슨 일인지, 그 아래 줄이 어떻게 하면 되는지입니다. 원래 오류 문구는 **자세히**를 누르면 보이고, 문제를 제보할 때 함께 붙여 주면 도움이 됩니다. 가장 흔한 경우는 카카오톡이 꺼져 있을 때입니다. 카카오톡을 켜고 로그인돼 있는지 확인한 뒤 **다시 시도**를 누르세요.
</details>

<details>
<summary><b>이전 대화가 조금밖에 안 보여요</b></summary>

방을 열면 최근 30개를 보여 주고, 맨 위까지 올릴 때마다 30개씩 더 불러옵니다(200개까지). 카카오톡은 숨겨 둔 채팅창을 위로 올려 이전 대화를 불러오게 하므로, 많이 올릴수록 몇 초씩 걸립니다. 그보다 오래된 대화는 카카오톡이나 인스타그램에서 보세요.
</details>

## 문의·제보

안 되는 점, 원하는 기능, 궁금한 점은 [GitHub 이슈](https://github.com/ghdtjdwn/oh-my-message/issues/new/choose)로 올려 주세요. 올라온 이슈는 모두 읽고, 고칠 점과 좋은 제안은 다음 버전에 반영합니다. 앱의 **설정 → 문의**에서 바로 열 수도 있습니다.

대화 내용, 방 이름, 전화번호 같은 개인정보는 이슈에 쓰지 마세요. 스크린샷은 `./omm demo` 화면이나 가린 것으로 올려 주세요.

## 업데이트와 제거

**업데이트:** 설치할 때와 같은 명령을 다시 실행합니다. 설정과 권한은 그대로 남습니다.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
```

이미 설치돼 있으면 "업데이트할까요?"만 묻고, 끝나면 실행 중인 앱을 다시 엽니다. 드물게 에이전트가 바뀐 업데이트는 끝날 때 권한을 다시 켜라고 알려 줍니다(문제 해결의 첫 항목).

**제거:** 앱, `omm` 명령, 설정, 캐시를 지웁니다. 카카오톡과 로그인은 그대로입니다.

```sh
~/.oh-my-message/scripts/uninstall.sh && rm -rf ~/.oh-my-message
```

**인스타그램을 나중에 추가:** 처음에 건너뛰었다면 이렇게 실행합니다.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | OMM_INSTAGRAM=1 sh
```

직접 받아 설치했다면 그 폴더에서 `git pull && ./scripts/install.sh`로 업데이트하고 `./scripts/uninstall.sh`로 제거합니다.

## 개발

`./omm demo`를 실행하면 가짜 대화로 채운 서버가 8766 포트에 뜹니다. 화면 작업과 스크린샷(`scripts/readme-shots.sh`)에 씁니다. 이 README의 사진도 모두 이 데모 데이터입니다. 점검은 `./omm selftest`로 하고, 화면 시험은 [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md)를 보세요.

## 만든 바탕

- [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli)(MIT): 카카오톡을 조작합니다. `patches/openkakao-cli`의 패치를 적용해 빌드합니다.
- [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli)(MIT): 인스타그램 로그인과 클라이언트를 맡습니다.
- 인스타그램 사진·동영상 업로드(실험 기능)는 [instagrapi](https://github.com/subzeroid/instagrapi)가 정리한 방식을 따릅니다.

카카오톡은 Kakao Corp., 인스타그램은 Meta Platforms, Inc., Claude와 Claude Code는 Anthropic, PBC, ChatGPT는 OpenAI의 상표입니다. 여기서는 oh-my-message가 함께 쓰거나 본뜬 대상을 설명하려고 이름만 씁니다.

## 라이선스

[MIT](LICENSE)
