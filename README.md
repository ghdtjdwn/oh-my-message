<p align="center"><b>English</b> · <a href="README.ko.md">한국어</a></p>

# oh-my-message

Read and answer your **KakaoTalk** chats and **Instagram DMs** in a macOS window that looks like an AI app: Claude Code, Claude or ChatGPT. At a glance it looks like you're working with an AI. It is actually your messenger.

![oh-my-message in the Claude Code look, showing a KakaoTalk group chat](docs/images/hero.png)

> [!WARNING]
> oh-my-message is an independent, unofficial project. It is not affiliated with or endorsed by Kakao, Meta (Instagram), Anthropic or OpenAI.
> - **KakaoTalk:** oh-my-message drives the official KakaoTalk app through macOS Accessibility.
> - **Instagram:** Instagram DMs go through an unofficial API (via [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli)). Instagram may ask you to verify your account.
>
> Follow your company's rules and the services' terms. You use it at your own risk.

## What makes it different

Tools nearby either hide your windows when someone walks by, or put a messenger in a terminal. oh-my-message keeps your real messengers working and changes only how they look:

- **Your real accounts, no new login for KakaoTalk.** It uses the KakaoTalk app you already have signed in. There is no protocol reimplementation and no database decryption.
- **Two messengers, one window.** KakaoTalk chats and Instagram DMs sit in the same sidebar.
- **A full chat client, not a viewer.** Messages arrive in real time. You can send text, photos, videos and any file, with a preview before sending.
- **Three looks, two languages.** Claude Code, Claude and ChatGPT looks follow your Mac's light or dark mode, and a slider makes the window see-through. The interface comes in English and Korean, and the Korean text matches each app's own Korean UI.
- **Nothing leaves your Mac.** The server listens on `127.0.0.1` only, and message contents are never written to disk.

| Claude look (light) | ChatGPT look (light) |
|---|---|
| ![Claude look with an Instagram DM](docs/images/look-claude.png) | ![ChatGPT look with a KakaoTalk chat](docs/images/look-chatgpt.png) |

Screenshots use made-up chats from the built-in demo mode.

## Requirements

- macOS 13 or later
- [KakaoTalk for Mac](https://apps.apple.com/app/id869223134), signed in. English or Korean UI both work.
- [Homebrew](https://brew.sh) and Xcode Command Line Tools (`xcode-select --install`)
- An Instagram account (optional)

oh-my-message builds from source: the install script compiles a patched [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli) with Rust (installed through Homebrew if missing) and the two small macOS apps with Swift. It takes a few minutes the first time.

## Install

```sh
git clone https://github.com/ghdtjdwn/oh-my-message.git
cd oh-my-message
./scripts/install.sh
```

The script checks what's missing, builds everything, links the `omm` command into `~/.local/bin` and opens the app from `~/Applications`. Keep the folder: the app runs from it.

## First launch

A short tutorial runs once and checks each step live. You can pick English or 한국어 on its first screen.

![First-run tutorial](docs/images/tutorial.png)

1. **Permissions.** Turn these on for **oh-my-message Agent**, the background helper that holds the permissions so app updates don't reset them.
   - **Accessibility** (System Settings → Privacy & Security → Accessibility) lets it read and send messages in the KakaoTalk app.
   - **Full Disk Access** (System Settings → Privacy & Security → Full Disk Access) lets it see KakaoTalk notifications, so new messages show up at once. The tutorial opens both panes, and a Finder window you can drag the agent from.
2. **KakaoTalk.** The tutorial checks that KakaoTalk is running and signed in. It can also set KakaoTalk to show on all desktops, which restarts the Dock once. Hiding KakaoTalk's own windows is on by default.
3. **Instagram (optional).** Log in with your username and password (and a two-factor code if asked). The password goes to instagram-cli once and is not stored by oh-my-message.
4. **Look.** Pick Claude Code, Claude or ChatGPT.

You can reopen the tutorial any time from **Settings → Tutorial**.

## Using it

- **Sidebar.** Instagram DMs are listed first, then KakaoTalk chats. In the Claude Code look, **Search** shows only KakaoTalk and **Artifacts** shows only Instagram; the other looks use their own names for the same two buttons.
- **Send.** Press <kbd>Return</kbd> to send and <kbd>Shift</kbd>+<kbd>Return</kbd> for a new line. Drop, paste or use **+** to attach photos, videos and files. A preview shows before sending.
- **Settings** (top right). Connection status with fix-it buttons, look, language, profile name, KakaoTalk window hiding and experiments. The slider next to it sets window opacity.
- **Use KakaoTalk itself.** Click KakaoTalk in the Dock or press <kbd>⌘</kbd><kbd>Tab</kbd>. Its windows come back where they were and hide again when you return.
- <kbd>⌘</kbd><kbd>\</kbd> collapses the sidebar. Drag the top bar to move the window, and double-click it to zoom.
- **Instagram photos and videos** are an experimental opt-in in Settings. Instagram retired the upload endpoint instagram-cli uses, so this sends media through a newer unofficial flow. The switch explains the risk before it turns on.

## How it works

```
oh-my-message.app (WKWebView) ──127.0.0.1:8765──▶ omm serve  (started and kept alive by oh-my-message Agent)
                                                   ├─ KakaoTalk: patched openkakao-cli ─▶ KakaoTalk app via Accessibility
                                                   │             kakao-axwatch: watches open chats for new rows
                                                   │             Notification Center: new messages in other chats
                                                   └─ Instagram: igd.mjs, a logged-in instagram-cli client kept running
```

What it does:
- It reads KakaoTalk chats from the app's on-screen interface and sends by typing into KakaoTalk's own window. KakaoTalk's windows stay off-screen while you use oh-my-message.
- It reads KakaoTalk notifications from Notification Center to learn which chat a new message is in.
- It keeps one instagram-cli session open for Instagram.

What it does not do:
- It does not log in to KakaoTalk servers, reimplement its protocol or decrypt its database.
- It does not save message contents to disk. Only the chat list and notification chat IDs are cached in `~/.cache/oh-my-message`.
- It does not send anything anywhere except to KakaoTalk and Instagram themselves.

More detail: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Troubleshooting

- **"Accessibility" or "Full Disk Access" still shows as missing.** Make sure the switch is on for **oh-my-message Agent**, not for the app or your terminal. If you rebuilt the agent, macOS treats it as a new app: remove it from the list with the minus button, then add it again.
- **KakaoTalk stops working when the window is full screen.** A full-screen window gets its own desktop, and KakaoTalk's windows aren't there. That's why the green button maximizes the window instead.
- **A KakaoTalk window flashes for a moment.** The first time you open a chat, KakaoTalk shows its new window briefly before it is moved off-screen. Chats you've opened before don't flash.
- **Two chats have the same name.** They are listed separately, with the member count for group chats. Pick the one you want; oh-my-message keeps only that chat's window open.
- **Instagram asks you to verify your account.** Verify it in the Instagram app, then log in again from Settings.

## Update and uninstall

```sh
git pull && ./scripts/install.sh     # update
./scripts/uninstall.sh               # remove the apps, the omm command, settings and caches
```

## Development

`./omm demo` starts a server with made-up chats on port 8766, which is handy for UI work and screenshots (`scripts/readme-shots.sh`). Run `./omm selftest`, then see [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) for the UI tests.

## Credits

- [openkakao-cli](https://github.com/JungHoonGhae/openkakao-cli) (MIT) drives KakaoTalk. oh-my-message builds it with the patches in `patches/openkakao-cli`.
- [instagram-cli](https://github.com/supreme-gg-gg/instagram-cli) (MIT) handles the Instagram login and client.
- The experimental Instagram media upload follows the flow documented by [instagrapi](https://github.com/subzeroid/instagrapi).

KakaoTalk is a trademark of Kakao Corp. Instagram is a trademark of Meta Platforms, Inc. Claude and Claude Code are trademarks of Anthropic, PBC. ChatGPT is a trademark of OpenAI. They are named here only to describe what oh-my-message works with or looks like.

## License

[MIT](LICENSE)
