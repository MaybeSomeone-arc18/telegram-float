# TelegramFloat

A small always-on-top Telegram panel for macOS. One keystroke and your chats are in the corner of the screen, floating above whatever you are doing. The same keystroke and they are gone.

<p align="center">
  <img src="docs/repo_hero.png" alt="The TelegramFloat panel floating over a dark desktop" width="820">
</p>

TelegramFloat is an unofficial wrapper around Telegram Web. It is not made by Telegram, not endorsed by Telegram, and has no connection to them. It is about 340 lines of Swift that load `https://web.telegram.org/k/` in a `WKWebView` and put a frame of their own around it.

## What it is

A window, not a client. There is no Telegram API here, no bot token, no API key, no account of its own. It opens the same Telegram Web you would open in Safari, and uses whatever session you sign in with there. Telegram sees a normal web browser.

What it actually adds is the frame around the chat:

- warm paper (`#FAF7F1`) instead of plain white, a hairline border (`#E7E1D5`), 22px rounded corners, a soft shadow, no title bar, no traffic lights
- one violet accent (`#6C5CE7`), used once: a thin line across the top that fades out at both ends
- that line brightens and pulses when there are unread messages, read from the page title
- the panel fades in and lifts 6px over 180ms when it opens, so it feels like it was already there

The chat inside is Telegram's own interface. It cannot be restyled from here, which is why the frame does as little as it can.

## Why

The point was to have the chat one keystroke away, sitting in a corner like a widget, without opening another app or another inbox.

A real macOS widget cannot do this. Widgets can only show what an app ships, and no app ships this chat. A small floating window is the version of the idea that actually works.

## Requirements

- macOS 13 Ventura or later. `build.sh` sets `LSMinimumSystemVersion` to 13.0.
- Xcode Command Line Tools, for `swiftc`. If you have never installed them:

```bash
xcode-select --install
```

That opens a system dialog, takes a few minutes, and needs no Apple developer account. Check it worked with `swiftc --version`.

## Install

One command. This clones the repo, builds the app, and opens it:

```bash
git clone https://github.com/MaybeSomeone-arc18/telegram-float.git ~/Applications/telegram-float && cd ~/Applications/telegram-float && ./build.sh
```

`build.sh` already has the executable bit set in the repo, but if git stripped it on your setup, run `chmod +x build.sh` and then `./build.sh`.

The app it builds lives at `~/Applications/telegram-float/TelegramFloat.app`. There is nothing to install anywhere else. To move it, move or copy that `.app` anywhere you like, as long as the folder is somewhere you will keep, since deleting the folder is also how you uninstall (see below).

## Build from source

```bash
git clone https://github.com/MaybeSomeone-arc18/telegram-float.git
cd telegram-float
./build.sh
```

`build.sh` does four things: compiles `TelegramFloat.swift` with `swiftc -O` into `TelegramFloat.app/Contents/MacOS/TelegramFloat`, writes the `Info.plist` (bundle id `local.sanskar.telegramfloat`, version 1.1, `LSUIElement` true so there is no Dock icon), ad-hoc signs the bundle with `codesign --sign -`, and opens it.

It deletes and rebuilds `TelegramFloat.app` each time, so run it again after any edit. The built app is in `.gitignore` and never gets committed.

## First launch

The panel opens on Telegram Web's sign-in page. Sign in the way you would in a browser: scan the QR code from Telegram on your phone (Settings, Devices, Link Desktop Device), or enter your phone number and the code Telegram sends you.

You do this once. The session is kept in the app's own WebKit data store at `~/Library/WebKit/local.sanskar.telegramfloat`, so later launches go straight to your chats.

Two-step verification, if you have it turned on, asks for your password here exactly as it does on the web.

## Using it

- It opens as a 400 by 620 window in the bottom right of the main screen, and can be resized down to 320 by 420.
- It remembers its position and size between launches, in `UserDefaults` under the key `windowFrame`.
- It floats above other windows, follows you across Spaces, and stays visible over full-screen apps.
- There is no Dock icon and no Cmd-Tab slot. It runs as an accessory app.
- Drag it from any empty part of the frame. Resize from its edges.
- A menu bar item with a chat bubble icon is its handle.

## Shortcuts

| Keys | What it does |
| --- | --- |
| Option-Space | Show or hide the panel from any app |
| Esc | Hide it, while the panel has focus |
| Cmd-V | Paste text or an image into the message box |
| Cmd-C, Cmd-X, Cmd-A, Cmd-Z | The usual editing keys, once the page has focus |
| Cmd-Q | Quit |

<p align="center">
  <img src="docs/repo_menubar.png" alt="The menu bar icon with its dropdown open next to the panel" width="620">
</p>

The menu bar icon holds Show or hide, Reload and Quit. Quit is the real exit; Esc only hides.

## Sending screenshots and files

The paperclip at the left of the message box opens a normal macOS file picker. You can also drag a file from Finder and drop it anywhere on the window.

For a screenshot straight into a chat, press Control-Shift-Cmd-4, drag the area, click into the message box, and press Cmd-V. The shot never lands on disk. Without Control it saves to your Desktop instead, and you can drag the file or its corner preview onto the window.

## Changing the colours and the frame

Everything visual is at the top of `TelegramFloat.swift`, and each change is one line plus a rebuild.

- Colours: the `Palette` enum. `paper`, `border` and `accent` are `NSColor` values written as sRGB floats, each with its hex in a comment. Change the floats, update the comment, done.
- Accent line brightness: the three `segment(...)` calls in `ShellView.draw`. The first number in each alpha is the resting brightness, the second is how much the unread pulse adds.
- Corner radius: `xRadius: 22` in `ShellView.draw`.
- Border thickness: `shell.lineWidth = 1`.
- Opening size: `NSRect(x: 0, y: 0, width: 400, height: 620)` in `buildWindow`. Minimum size is the `window.minSize` line just below it.
- Gap between frame and chat: the four `constant:` values in the `NSLayoutConstraint.activate` block, currently 9 on the sides and bottom and 15 at the top to clear the accent line.
- Hotkey: `RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), ...)` in `registerHotKey`. Change `optionKey` to `cmdKey`, `controlKey` or `shiftKey`, or `kVK_Space` to another key code.
- Labels: the menu items and the window title say "Instinct", which is what it was built under. They are plain strings in `buildMenu` and `buildStatusItem` if you want your own name there.
- The page it loads: the `webView.load` line in `buildWindow`. Telegram Web also runs at `https://web.telegram.org/a/`, which is the other of its two clients.

## How it works underneath

One file, four pieces.

- **ShellView** is an `NSView` that draws the whole frame in `draw`: a rounded rect filled with paper and stroked with the border colour, then three rounded bars of the accent colour stacked at the top, each narrower and brighter than the last, which is what makes the line look like it fades at both ends. A `glow` value from 0 to 1 lifts their alpha, and that is the unread pulse.
- **The window** is a plain `NSWindow` with `.floating` level, `canJoinAllSpaces` and `fullScreenAuxiliary` collection behaviour, a transparent title bar, and its three traffic lights hidden. Show and hide animate `alphaValue` and the frame origin.
- **The web view** is a `WKWebView` on the default data store, inset 9pt from the frame with a 14pt corner radius of its own. It handles two things the page needs: `runOpenPanelWith` for the paperclip, which opens an `NSOpenPanel` as a sheet, and an Edit menu in `buildMenu`, without which macOS swallows Cmd-V and beeps.
- **The hotkey** is Carbon's `RegisterEventHotKey`, the only API that gives a global shortcut without accessibility permissions. Esc is a local key monitor, so it only works while the panel is frontmost. Unread state is polled every 2 seconds from `webView.title`, which Telegram Web prefixes with the count as in `(3) Telegram`.

No analytics, no telemetry, no background network traffic of its own. The only connections are the ones Telegram Web makes. It stores no credentials: the Telegram session lives in the WebKit cookie store, the same place Safari would keep it.

## Troubleshooting

**Cmd-V beeps and nothing pastes.** macOS beeps when the paste has nowhere to go. Click so the cursor is actually blinking in the message box, then press Cmd-V. If it still beeps, you are running a build from before 1.1, which had no Edit menu at all. Rebuild with `./build.sh` and check that `buildMenu` is in your copy of the source.

**The paperclip does nothing.** Same cause: before 1.1 there was no `runOpenPanelWith`, so the page's file picker request had nowhere to go. Rebuild. If it is current and still silent, the picker may have opened as a sheet behind the panel; press Esc to dismiss whatever is in front, then click the paperclip again.

**A pasted image does nothing.** Telegram Web accepts an image paste only when the message box has focus and the chat has finished loading. Click into the box, wait for the chat to draw, then paste. Files dragged onto the window work regardless.

**The window is off-screen or on a monitor that is gone.** It restores the last frame it saved, so a frame from a disconnected display can land outside the visible area. Reset it and relaunch:

```bash
defaults delete local.sanskar.telegramfloat windowFrame
```

**Option-Space does nothing.** Either another app already owns that combination, or TelegramFloat is not running. Check for the menu bar icon first. `RegisterEventHotKey` fails quietly when the combination is taken, so the fix is to free the shortcut or change it in `registerHotKey` (see above) and rebuild. If you see the panel for a moment and then it disappears, something else is stealing focus; click the menu bar icon instead.

**No Dock icon, so how do I find it.** That is deliberate, `LSUIElement` is true. Look for the chat bubble in the menu bar, top right.

**Blank or white window.** Telegram Web needs a network connection and a moment to load. Use Reload from the menu bar icon. If it stays blank, quit and reopen, which rebuilds the web view from scratch.

**macOS says the app is damaged or cannot be opened.** It is ad-hoc signed, not notarized. A build you made yourself has no quarantine flag, so this normally does not happen. If it does, run `xattr -dr com.apple.quarantine TelegramFloat.app`, or allow it under System Settings, Privacy and Security.

**The accent line stops pulsing.** The pulse reads the unread count from the page title. If Telegram Web changes that format, the line simply stops reacting and the chat keeps working.

**It is signed out every launch.** The session is stored per bundle id. If you changed `CFBundleIdentifier` in `build.sh`, or built into a different folder, you get a fresh data store and a fresh sign-in.

## Removing it completely

1. Quit from the menu bar icon, or press Cmd-Q while the panel has focus.
2. Delete the folder you cloned or built it in. Nothing was installed anywhere else.
3. Optional, if you also want the saved login and window position gone:

```bash
rm -f ~/Library/Preferences/local.sanskar.telegramfloat.plist
rm -rf ~/Library/WebKit/local.sanskar.telegramfloat
```

Signing out inside Telegram Web (Settings, Devices, Terminate) ends the session there too. Deleting the app does not sign you out on your phone or on any other device.

## State of the project

Early, and honest about it.

- The source has been built and run on one Mac, on one macOS version. It has not been tried on other machines or other releases, and there are no tests.
- Treat it as a starting point. Small things may need fixing on your setup.
- It is ad-hoc signed rather than notarized, because notarizing needs a paid Apple developer account. Building it yourself is the supported path.
- Option-Space is taken from every other app while this runs.
- It is a web view, so anything Telegram Web changes appears here without a rebuild, including things that break the unread pulse.

Bug reports and patches are welcome through issues and pull requests.

## Files

| File | What it is |
| --- | --- |
| `TelegramFloat.swift` | The whole app: window, frame, menu, hotkey, file picker, unread pulse |
| `build.sh` | Builds and signs `TelegramFloat.app` from the source |
| `docs/repo_hero.png` | The panel floating over a desktop, used at the top of this page |
| `docs/repo_menubar.png` | The menu bar icon and its menu |
| `LICENSE` | MIT |

## Version

**1.1** adds the two things that made 1.0 feel broken: an Edit menu, so Cmd-V reaches the page instead of being swallowed with a beep, and a file picker behind the paperclip, so clicking it opens a panel.

**1.0** was the first build: floating frame, hotkey, menu bar item, unread pulse.

## License

MIT. See `LICENSE`.

Not affiliated with, endorsed by, or connected to Telegram Messenger LLP. "Telegram" is used only to describe what this window displays.
