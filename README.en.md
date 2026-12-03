<p align="center"><a href="README.md">한국어</a> · <b>English</b></p>

<p align="center"><img src="docs/images/icon.png" width="96" alt="oh-my-message icon"></p>
<h1 align="center">oh-my-message</h1>

<p align="center">A macOS app for your KakaoTalk chats and Instagram DMs, in <b>a window that looks like an AI app</b><br>
Three looks: Claude Code · Claude · ChatGPT · English and Korean</p>

<p align="center"><img src="docs/images/hero.png" alt="oh-my-message in the Claude Code look, showing a KakaoTalk group chat" width="860"></p>

> [!WARNING]
> oh-my-message is an independent, unofficial project. It is not affiliated with or endorsed by Kakao, Meta (Instagram), Anthropic or OpenAI.
> - **KakaoTalk:** oh-my-message drives the official KakaoTalk app through macOS Accessibility.
> - **Instagram:** DMs go through an unofficial API (via [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli)), so Instagram may ask you to verify your account.
>
> Follow your company's rules and the services' terms. You use it at your own risk.

**Install:** on a Mac signed in to KakaoTalk, open Terminal and paste one line. It's free, shows what it will change, and asks before installing.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
```

macOS 13 or later · details under [Install](#1-install-one-command) · [한국어](README.md)

## Why

Checking one KakaoTalk message at work means opening a bright yellow messenger window, and you end up hiding it whenever someone walks by. A Claude or ChatGPT window, on the other hand, can stay open all day and nobody looks twice.

So oh-my-message **keeps your messengers and changes only how they look**:

- **You really chat.** Unlike "boss key" apps that only hide windows, messages arrive in real time and you answer right there.
- **KakaoTalk and Instagram in one window.** You don't have to switch between two messengers.
- **No new login.** It uses the KakaoTalk app you're already signed in to.
- **Nothing leaves your Mac.** The server listens on `127.0.0.1` only, and message contents are never written to disk.

## How to use it

### 1. Install (one command)

1. Open KakaoTalk for Mac and sign in.
2. Open **Terminal** (search for `Terminal` in Spotlight, or Applications → Utilities → Terminal).
3. Paste this line and press <kbd>Return</kbd>.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
```

The app opens by itself in 1 to 3 minutes. From there, follow the walkthrough in the app.

- **It asks, then installs what it needs.** If Apple's free developer tools (Xcode Command Line Tools) are missing, it installs them first. That adds 5 to 10 minutes and asks for your Mac password once. The password doesn't show as you type: type it and press <kbd>Return</kbd>.
- **It asks about Instagram.** Instagram DMs need [Homebrew](https://brew.sh). If it's missing, the installer asks whether to install it (`y`, about 5 minutes). Press <kbd>Return</kbd> to skip if you only use KakaoTalk.
- **You won't see an "unidentified developer" warning.** The app is built on your Mac instead of downloaded. This project is not notarized by Apple.
- The app runs from the `~/.oh-my-message` folder. Don't delete it.

#### Before you install

The install command shows what it will change and **asks first**. Answer `n` to stop at any point.

**What it asks before doing**

| When | What |
|---|---|
| Apple's developer tools are missing | Installs the Xcode Command Line Tools (free) from Apple. 5 to 10 minutes, needs your Mac password. |
| Starting the install | Adds what's listed under "What gets added to this Mac". |
| Homebrew is missing | Asks whether to install [Homebrew](https://brew.sh) for Instagram. Skips by default. |

**What gets added to this Mac** (uninstall: `~/.oh-my-message/scripts/uninstall.sh`)

| What | Where |
|---|---|
| This repository (the app runs from it) | `~/.oh-my-message` |
| KakaoTalk engine: a patched [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli), downloaded as the [file](https://github.com/ghdtjdwn/oh-my-message/releases/tag/engine) GitHub Actions built from this repository's patches | `~/.local/bin/openkakao-cli` |
| The `omm` command | `~/.local/bin/omm` |
| The app | `~/Applications/oh-my-message.app` |
| The agent (background app that holds the permissions) | `~/Library/Application Support/oh-my-message/` |
| Settings and caches (no messages) | `~/.cache/oh-my-message/` |
| If you chose Instagram: instagram-cli | Homebrew |

**What happens by itself while you use it**

| What | Good to know |
|---|---|
| Opening the app starts the agent, which runs a server only this Mac can reach (`127.0.0.1:8765`). | It keeps running after you close the app and stops when you log out or restart. It doesn't start at login. To stop it: `pkill -f "oh-my-message Agent"`. |
| KakaoTalk windows are kept off screen, and chats are read and sent through Accessibility. | Go to KakaoTalk and its windows come back; come back here and they hide again. You can turn this off in Settings. |
| KakaoTalk **chat windows are closed**, except the chat you're viewing. | The main KakaoTalk window stays. |
| Opening a chat marks it as **read** in KakaoTalk and Instagram too. | The same as opening it in the real app. |
| It reads the macOS Notification Center history to know which chat got a new message. | That's why it needs Full Disk Access. |
| Messages are never written to disk and go nowhere but KakaoTalk and Instagram. | Only the chat list and notification chat numbers are kept in `~/.cache/oh-my-message`. |
| Installing, updating or uninstalling downloads one empty file from GitHub. | That counts installs (GitHub only counts downloads). Nothing is sent, and the app sends nothing while you use it. Turn off with `OMM_NO_STATS=1`. |

The install doesn't touch permissions. You turn on Accessibility and Full Disk Access yourself when the app first opens.

<details>
<summary>Installing by hand</summary>

You can download it to any folder. The install script shows the same summary and asks first.

```sh
git clone https://github.com/ghdtjdwn/oh-my-message.git
cd oh-my-message
./scripts/install.sh
```

Environment variables: `OMM_BUILD_ENGINE=1` (build the engine with Rust instead of downloading it), `OMM_INSTAGRAM=1` (install Homebrew without asking if it's missing), `OMM_SKIP_INSTAGRAM=1` (skip Instagram), `OMM_YES=1` (don't ask), `OMM_NO_STATS=1` (don't count the install).
</details>

### 2. First launch: a one-minute walkthrough

<img src="docs/images/tutorial.png" alt="First-run tutorial" width="860">

The walkthrough runs once and checks each step live. You can pick English or 한국어 on its first screen.

| Step | What happens |
|---|---|
| **Permissions** | Turn on two permissions for **oh-my-message Agent**. Accessibility lets it read and send KakaoTalk messages, and Full Disk Access lets it see new-message notifications. It opens System Settings and a Finder window to drag the agent from. |
| **KakaoTalk** | Checks that KakaoTalk is running and signed in. One button sets KakaoTalk to show on all desktops. |
| **Instagram** (optional) | Log in with your username and password. If Instagram asks, enter the code from your authenticator app, SMS, a backup code or an email security code right there. The password is not stored. |
| **Look** | Pick Claude Code, Claude or ChatGPT. |

You can reopen it later from **Settings → Tutorial**.

### 3. Pick a look

<table>
  <tr>
    <td width="33%" align="center"><img src="docs/images/hero.png" alt="Claude Code look"><br><b>Claude Code</b><br><sub>Like a coding app</sub></td>
    <td width="33%" align="center"><img src="docs/images/look-claude.png" alt="Claude look"><br><b>Claude</b><br><sub>Warm colors, serif replies</sub></td>
    <td width="33%" align="center"><img src="docs/images/look-chatgpt.png" alt="ChatGPT look"><br><b>ChatGPT</b><br><sub>Neutral and minimal</sub></td>
  </tr>
</table>

All three follow your Mac's light or dark mode. In Korean, each look uses its app's own Korean wording.

### 4. Chat

- **Pick a chat.** The sidebar lists Instagram DMs, then KakaoTalk chats. In the Claude Code look, **Search** shows only KakaoTalk and **Artifacts** shows only Instagram.
- **Send.** Press <kbd>Return</kbd> to send and <kbd>Shift</kbd>+<kbd>Return</kbd> for a new line.
- **Send files.** Drop, paste or use **+** to attach photos, videos and files. A preview shows before sending.
- **Use KakaoTalk itself.** Click KakaoTalk in the Dock. Its hidden windows come back where they were, and hide again when you return here. While you're in KakaoTalk, oh-my-message doesn't hide or reopen its windows.
- **The window.** <kbd>⌘</kbd><kbd>\</kbd> collapses the sidebar, and you drag the top bar to move the window. The slider at the top right makes the window see-through.
- **Refresh.** A chat updates by itself when new messages arrive, and while it reads, the design's "generating" indicator shows below the messages. Below the last message, ↻ shows when the chat was last checked; click it to refresh by hand. It turns into a check when done.
- **Text size.** <kbd>⌘</kbd><kbd>+</kbd> makes it bigger, <kbd>⌘</kbd><kbd>-</kbd> smaller, <kbd>⌘</kbd><kbd>0</kbd> back to default. It's remembered next time.

### 5. Settings

<img src="docs/images/settings.png" alt="Settings panel" width="860">

The button at the top right opens Settings:
- **Connections** shows the status of KakaoTalk, the permissions and Instagram, with a fix-it button next to anything that isn't ready.
- **Other settings:** look, language, profile name and KakaoTalk window hiding.
- **Keep chats open for faster switching:** off by default. KakaoTalk chat windows close as soon as you move to another chat, so reopening one takes about 4 seconds. Turn it on and chats you've seen stay open, hidden, and reopen in under half a second; they close, except the one you're viewing, when you leave oh-my-message. While a chat stays open, KakaoTalk may mark its new messages as read.
- **Experimental:** sending Instagram photos and videos is a separate opt-in. It explains the risk before it turns on.
- **Feedback:** **Report a problem** and **Suggest or ask** open a GitHub issue form. A problem report fills in your macOS and KakaoTalk versions.

## Requirements

- macOS 13 or later (Apple silicon or Intel)
- [KakaoTalk for Mac](https://apps.apple.com/app/id869223134), signed in. English or Korean UI both work.
- Xcode Command Line Tools (the install command installs them if they're missing)
- For Instagram: [Homebrew](https://brew.sh) (the install command offers to install it) and an Instagram account (optional)

Nothing costs money.

## How it works

```
oh-my-message.app (WKWebView) ──127.0.0.1:8765──▶ omm serve  (started and kept alive by oh-my-message Agent)
                                                   ├─ KakaoTalk: patched openkakao-cli ─▶ KakaoTalk app via Accessibility
                                                   │             kakao-axwatch: watches open chats for new rows
                                                   │             Notification Center: new messages in other chats
                                                   └─ Instagram: igd.mjs, a logged-in instagram-cli client kept running
```

| What it does | What it does not do |
|---|---|
| Reads chats from the KakaoTalk app's interface and sends by typing into KakaoTalk's own window. KakaoTalk's windows stay off-screen while you use it. | Log in to KakaoTalk servers, reimplement its protocol or decrypt its database. |
| Reads KakaoTalk notifications to learn which chat a new message is in. | Save message contents to disk (only the chat list and notification chat IDs are kept in `~/.cache/oh-my-message`). |
| Keeps one instagram-cli session open for Instagram. | Send anything anywhere except to KakaoTalk and Instagram themselves. |

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Troubleshooting

<details>
<summary><b>Accessibility or Full Disk Access still shows as missing</b></summary>

Make sure the switch is on for **oh-my-message Agent**, not for the app or your terminal. If you rebuilt the agent, macOS treats it as a new app: remove it from the list with the minus button, then add it again.
</details>

<details>
<summary><b>KakaoTalk stops working when the window is full screen</b></summary>

A full-screen window gets its own desktop, and KakaoTalk's windows aren't there. That's why the green button maximizes the window instead.
</details>

<details>
<summary><b>A KakaoTalk window flashes for a moment</b></summary>

When you open a chat, KakaoTalk shows its new window briefly before it is moved off-screen. Only the chat you're viewing keeps a KakaoTalk window: switching chats, going home or to Instagram closes the others right away. So a chat you saw before flashes again and takes about 4 seconds to reopen. Turn on **Keep chats open for faster switching** in Settings to keep seen chats open: reopening one is then fast and shows no window.
</details>

<details>
<summary><b>Two chats have the same name</b></summary>

They are listed separately, with the member count for group chats. Pick the one you want, and oh-my-message keeps only that chat's window open.
</details>

<details>
<summary><b>Instagram asks you to verify your account</b></summary>

Verify it in the Instagram app, then log in again from Settings.
</details>

<details>
<summary><b>"KakaoTalk's input box for this chat already has unsent text"</b></summary>

If that chat's input box in KakaoTalk still holds text you didn't send, oh-my-message won't overwrite it and stops. Click **Move it here and send** next to the error: the leftover text moves into oh-my-message's input box and your message goes out. Or clear or send it in KakaoTalk, then **Retry**.
</details>

<details>
<summary><b>An error shows up</b></summary>

Errors show as a card: the bold red line says what happened, the line below says what to do. The original error text is under **Details**; paste it into a bug report if you file one. The most common case is KakaoTalk being closed: open KakaoTalk, check you're signed in, then press **Retry**.
</details>

<details>
<summary><b>I can only see a few earlier messages</b></summary>

A chat opens with its latest 30 messages; each time you scroll to the top it loads 30 more, up to 200. For KakaoTalk this scrolls the hidden chat window up so it loads earlier messages, so it takes a few seconds as you go further. Look at anything older in KakaoTalk or Instagram.
</details>

## Feedback

Something broken, a feature you want, or a question? Open a [GitHub issue](https://github.com/ghdtjdwn/oh-my-message/issues/new/choose). Every issue is read, and fixes and good ideas go into the next version. You can also open one from **Settings → Feedback** in the app.

Please keep chat contents, chat names, phone numbers and other personal data out of issues. Screenshots from `./omm demo` or redacted ones are welcome.

## Update and uninstall

**Update:** run the install command again. Your settings and permissions stay.

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | sh
```

When it's already installed, it only asks "Update?" and reopens a running app at the end. Once in a while an update changes the agent; the installer then tells you to turn the permissions on again (see the first Troubleshooting item).

**Uninstall:** removes the apps, the `omm` command, settings and caches. KakaoTalk and your sign-in stay.

```sh
~/.oh-my-message/scripts/uninstall.sh && rm -rf ~/.oh-my-message
```

**Add Instagram later:** if you skipped it at first, run:

```sh
curl -fsSL https://raw.githubusercontent.com/ghdtjdwn/oh-my-message/main/scripts/get.sh | OMM_INSTAGRAM=1 sh
```

If you installed by hand, update with `git pull && ./scripts/install.sh` and uninstall with `./scripts/uninstall.sh` in that folder.

## Development

`./omm demo` starts a server with made-up chats on port 8766, for UI work and screenshots (`scripts/readme-shots.sh`). Every picture in this README comes from that demo data. Run `./omm selftest`, and see [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for the UI tests.

## Credits

- [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli) (MIT) drives KakaoTalk. oh-my-message builds it with the patches in `patches/openkakao-cli`.
- [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli) (MIT) handles the Instagram login and client.
- The experimental Instagram media upload follows the flow documented by [instagrapi](https://github.com/subzeroid/instagrapi).

KakaoTalk is a trademark of Kakao Corp. Instagram is a trademark of Meta Platforms, Inc. Claude and Claude Code are trademarks of Anthropic, PBC. ChatGPT is a trademark of OpenAI. They are named here only to describe what oh-my-message works with or looks like.

## License

[MIT](LICENSE)
