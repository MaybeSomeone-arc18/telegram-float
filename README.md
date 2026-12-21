# TelegramFloat

A small always-on-top Telegram panel for macOS. One keystroke and the chat is in the corner of the screen, floating above everything. The same keystroke and it is gone.

<p align="center">
  <img src="preview.png" alt="The paper and violet frame with a Telegram chat inside" width="420">
</p>

## What it is

A thin wrapper: about 340 lines of Swift that put `https://web.telegram.org/k/` inside a `WKWebView` and wrap it in a window with a frame of its own. It is not a Telegram client. No Telegram API, no bot token, no API keys. It loads the same Telegram Web you would open in Safari and uses whatever session you sign in with there.

What it actually designs is the frame around the chat:

- warm paper (`#FAF7F1`) instead of plain white, a hairline border (`#E7E1D5`), 22px rounded corners, soft shadow, no title bar, no traffic lights
- one violet accent (`#6C5CE7`) used twice: a thin line across the top that fades at both ends, and nothing else
- that line brightens and pulses when there are unread messages, read from the page title
- the panel fades in and lifts 6px in 180ms when it opens, so it feels like it was always there

The chat inside is Telegram's own interface. It cannot be restyled from here, which is why the frame does as little as possible.

## Why

I wanted the chat one keystroke away, sitting in a corner like a widget, without opening another app or another inbox.

A real macOS widget cannot do this. Widgets can only show what an app ships, and no app ships this chat. A small floating window is the version of the idea that actually works.

## Requirements

- macOS 13 Ventura or later. The build sets `LSMinimumSystemVersion` to 13.0.
- Xcode Command Line Tools, for `swiftc`. Install them with `xcode-select --install` if you do not have them.

## Build

```bash
chmod +x build.sh
./build.sh
```

`build.sh` compiles `TelegramFloat.swift` into `TelegramFloat.app` in the same folder, writes the `Info.plist`, ad-hoc signs the app, and opens it. There is nothing to install anywhere else. To rebuild after an edit, run it again.

## What you get

- A 400 by 620 window in the bottom right of the main screen on first launch. Resizable down to 320 by 420.
- It remembers its position and size between launches.
- It floats above other windows, follows you across Spaces, and shows above full-screen apps.
- No Dock icon. It runs as an accessory app, so it never takes a Dock slot or a Cmd-Tab slot.
- A menu bar item with a chat bubble icon.

## Shortcuts

| Keys | What it does |
| --- | --- |
| Option-Space | Show or hide the panel from anywhere |
| Esc | Hide it, while the panel has focus |
| Cmd-V | Paste, including images straight from the clipboard |
| Cmd-Q | Quit |

The menu bar icon has Show or hide, Reload and Quit. You can drag the window from any empty part of the frame, and resize from its edges.

## First launch

It opens on Telegram Web's sign-in. Sign in the usual way, either by scanning the QR code from Telegram on your phone or with your phone number and the code Telegram sends. You do this once. The session is stored in the app's own WebKit data store, so later launches go straight to your chats.

## Sending screenshots and files

The paperclip in the message box opens a normal macOS file picker. You can also drag a file from Finder and drop it on the window.

For a screenshot straight into a chat, press Control-Shift-Cmd-4, drag the area, click the message box, and press Cmd-V. Without Control the shot lands on your Desktop instead and you can drag it onto the window.

## Removing it completely

1. Quit from the menu bar icon, or press Cmd-Q while it is focused.
2. Delete the folder you built it in. Nothing was installed outside it.
3. Optional, if you also want the saved login and window position gone: delete `~/Library/Preferences/local.sanskar.telegramfloat.plist` and the `local.sanskar.telegramfloat` folder under `~/Library/WebKit`. Signing out inside Telegram Web ends the session too.

Deleting the app does not sign you out on your phone or on any other device.

## Notes and limits

- This source has been built on one Mac. It has not been run on other machines or other macOS versions, and there are no tests. Treat it as a starting point and expect to fix small things on your setup.
- The app is ad-hoc signed, not notarized. Because you build it yourself there is no quarantine flag on it, so it should launch normally. If macOS does object, allow it in System Settings, Privacy and Security.
- Option-Space is a global hotkey, so it takes that combination from every other app while this is running.
- The unread pulse depends on Telegram Web putting the unread count at the start of the page title, which is what it does today. If that changes, the line simply stops pulsing and the chat keeps working.
- It is a web view, so anything Telegram Web changes shows up here without a rebuild.

## Files

| File | What it is |
| --- | --- |
| `TelegramFloat.swift` | The whole app: window, frame, menu, hotkey, unread pulse |
| `build.sh` | Builds `TelegramFloat.app` from the source |
| `preview.png` | The frame design |

## Version

1.1. The first version had two gaps that made it feel broken: there was no Edit menu, so Cmd-V never reached the page and macOS just beeped, and the paperclip had no file picker behind it, so clicking it did nothing. 1.1 adds both.
