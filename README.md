# TelegramFloat

A small always-on-top Telegram panel. One keystroke and your chats are in the corner of the screen, floating above whatever you are doing. The same keystroke and they are gone.

Two builds of the same idea live in this repo:

- **Windows and macOS**, in `rust/`: a Tauri 2 app written in Rust. A Windows user wants this one, and the quick start is right below.
- **macOS**, at the root: `TelegramFloat.swift`, the original native Swift app. Smaller, needs nothing but Xcode, and still the nicer of the two on a Mac.

<p align="center">
  <img src="docs/repo_hero.png" alt="The TelegramFloat panel floating over a dark desktop" width="820">
</p>

<p align="center"><sub>The screenshots show the macOS build. The Rust build looks the same apart from its title bar.</sub></p>

TelegramFloat is an unofficial wrapper around Telegram Web. It is not made by Telegram, not endorsed by Telegram, and has no connection to them.

## Which build do I want?

| Your machine | Build | Where |
| --- | --- | --- |
| Windows 10 or 11 | the Rust build | `rust/`, quick start below |
| macOS 13 or later | the Rust build, or the Swift build for the original | `rust/` or `TelegramFloat.swift` |
| Linux | neither, yet | the Rust build would need a GTK webview and has not been wired up or tried |

Both do the same job: a floating panel with Telegram Web inside, a hotkey to show and hide it, and a tray icon for the rest.

## Windows: quick start

1. **Install Rust** if you do not have it: [rustup.rs](https://rustup.rs). On Windows the installer offers to add the Visual Studio C++ build tools, which the Rust compiler needs. Say yes.
2. **Check WebView2.** Windows 11, and almost every Windows 10 machine, already has it. If the panel opens blank later, install the [WebView2 runtime](https://developer.microsoft.com/microsoft-edge/webview2/).
3. **Get it and run it.**

```bat
git clone https://github.com/MaybeSomeone-arc18/telegram-float.git
cd telegram-float\rust
cargo run --release
```

The first build downloads and compiles a few hundred crates, which takes several minutes. After that the panel opens. The binary is at `rust\target\release\telegram-float.exe`, and you can copy it anywhere and double-click it.

**Without a Rust toolchain.** Every push builds the app on GitHub's Windows and macOS runners. Open the latest green run of the `build` workflow under **Actions**, download the `telegram-float-windows` artifact, unzip it, and run `telegram-float.exe`. The build is unsigned, so SmartScreen will say "Windows protected your PC": click **More info**, then **Run anyway**. There is no installer yet.

`Alt+Space` shows and hides the panel, `Esc` hides it, and the tray icon holds Show / hide, Reload and Quit. The first launch asks you to sign in to Telegram, once, exactly as the website does.

## The Rust build

`rust/` is a Tauri 2 app: Rust around the system webview, which is WebView2 on Windows and WKWebView on macOS. Same idea as the Swift build, with no platform-specific code.

What it does:

- one always-on-top window, 420 by 720, resizable down to 320 by 460, with the system title bar
- `Alt+Space` shows and hides it from any app, and `Esc` hides it while it has focus
- a tray icon with Show / hide, Reload Telegram and Quit
- loads `https://web.telegram.org/k/`, the same Telegram Web client the Swift build uses
- the paper and violet frame: `#FAF7F1` mount, `#E7E1D5` hairline, a `#6C5CE7` accent line fading out at both ends
- on macOS it runs without a Dock icon, like the Swift build

### What is different from the Swift build

Said plainly, because it is a real trade-off:

- **The frame is a style shim, not a native shell.** The Swift build draws a paper shell in AppKit and insets the webview inside it. On Windows there is nothing to draw a shell around: the webview is the window. So the Rust build injects a small stylesheet and two overlay elements into the page as it loads, the `SHIM` constant in `rust/src/main.rs`, which paint the paper border and the accent line over Telegram's own page. From a step back it looks the same, but the border covers the outer 9 pixels of the page rather than sitting around it, and the window keeps its native title bar and buttons.
- **No unread pulse.** The Swift build reads the unread count from the page title and brightens the accent line. The Rust build does not do that yet, so its line sits still.
- **No remembered position or size.** It opens at its default size every launch.
- **No fade-in.** It appears.

Everything else matches: the same page, the same Telegram session, the same hotkey, the same tray.

### Changing the colours, the hotkey and the page

All of it is in `rust/src/main.rs`.

- **Colours:** the `css` array inside `SHIM`. `#FAF7F1` paper, `#E7E1D5` hairline, `#6C5CE7` accent.
- **Border thickness:** the `9px` in the `border:` line of that same array, and the same number in `rust/ui/index.html` if you want the fallback page to match.
- **Hotkey:** set `TELEGRAM_FLOAT_HOTKEY` before launching, no rebuild needed. The default is `Alt+Space`, which on Windows is also the system window-menu key, so if it fights with something use `Ctrl+Alt+T`:

```bat
set TELEGRAM_FLOAT_HOTKEY=Ctrl+Alt+T
telegram-float.exe
```

On macOS: `TELEGRAM_FLOAT_HOTKEY=Ctrl+Alt+T ./telegram-float`.

- **The page:** `START_URL`. Telegram Web also runs at `https://web.telegram.org/a/`, the other of its two clients.
- **Window size:** the `.inner_size(420.0, 720.0)` line in `build_window`.

### Building it yourself

```bash
cd rust
cargo build --release
```

Rust 1.77 or newer, and on Windows the MSVC build tools rustup offers. Nothing else: no Node, no npm, no Tauri CLI. The webview, the tray and the global hotkey all come from the system.

### How far it has been tested

It compiles on GitHub's `windows-latest` and `macos-latest` runners on every push, in `.github/workflows/build.yml`. That is all that has been proven so far. Nobody has signed into Telegram in it yet: there was no Windows machine to run it on while it was written. Treat it as a first cut, and open an issue with what breaks.

## The macOS build (Swift)

### What it is

A window, not a client. There is no Telegram API here, no bot token, no API key, no account of its own. It opens the same Telegram Web you would open in Safari, and uses whatever session you sign in with there. Telegram sees a normal web browser.

What it actually adds is the frame around the chat:

- warm paper (`#FAF7F1`) instead of plain white, a hairline border (`#E7E1D5`), 22px rounded corners, a soft shadow, no title bar, no traffic lights
- one violet accent (`#6C5CE7`), used once: a thin line across the top that fades out at both ends
- that line brightens and pulses when there are unread messages, read from the page title
- the panel fades in and lifts 6px over 180ms when it opens, so it feels like it was already there

The chat inside is Telegram's own interface. It cannot be restyled from here, which is why the frame does as little as it can.

### Why

The point was to have the chat one keystroke away, sitting in a corner like a widget, without opening another app or another inbox.

A real macOS widget cannot do this. Widgets can only show what an app ships, and no app ships this chat. A small floating window is the version of the idea that actually works.

### Requirements

- macOS 13 Ventura or later. `build.sh` sets `LSMinimumSystemVersion` to 13.0.
- Xcode Command Line Tools, for `swiftc`. If you have never installed them:

```bash
xcode-select --install
```

That opens a system dialog, takes a few minutes, and needs no Apple developer account. Check it worked with `swiftc --version`.

### Install

One command. This clones the repo, builds the app, and opens it:

```bash
git clone https://github.com/MaybeSomeone-arc18/telegram-float.git ~/Applications/telegram-float && cd ~/Applications/telegram-float && ./build.sh
```

`build.sh` already has the executable bit set in the repo, but if git stripped it on your setup, run `chmod +x build.sh` and then `./build.sh`.

The app it builds lives at `~/Applications/telegram-float/TelegramFloat.app`. There is nothing to install anywhere else. To move it, move or copy that `.app` anywhere you like, as long as the folder is somewhere you will keep, since deleting the folder is also how you uninstall (see below).

### Build from source

```bash
git clone https://github.com/MaybeSomeone-arc18/telegram-float.git
cd telegram-float
./build.sh
```

`build.sh` does four things: compiles `TelegramFloat.swift` with `swiftc -O` into `TelegramFloat.app/Contents/MacOS/TelegramFloat`, writes the `Info.plist` (bundle id `local.sanskar.telegramfloat`, version 1.1, `LSUIElement` true so there is no Dock icon), ad-hoc signs the bundle with `codesign --sign -`, and opens it.

It deletes and rebuilds `TelegramFloat.app` each time, so run it again after any edit. The built app is in `.gitignore` and never gets committed.

### First launch

The panel opens on Telegram Web's sign-in page. Sign in the way you would in a browser: scan the QR code from Telegram on your phone (Settings, Devices, Link Desktop Device), or enter your phone number and the code Telegram sends you.

You do this once. The session is kept in the app's own WebKit data store at `~/Library/WebKit/local.sanskar.telegramfloat`, so later launches go straight to your chats.

Two-step verification, if you have it turned on, asks for your password here exactly as it does on the web.

### Using it

- It opens as a 400 by 620 window in the bottom right of the main screen, and can be resized down to 320 by 420.
- It remembers its position and size between launches, in `UserDefaults` under the key `windowFrame`.
- It floats above other windows, follows you across Spaces, and stays visible over full-screen apps.
- There is no Dock icon and no Cmd-Tab slot. It runs as an accessory app.
- Drag it from any empty part of the frame. Resize from its edges.
- A menu bar item with a chat bubble icon is its handle.

### Shortcuts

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

### Sending screenshots and files

The paperclip at the left of the message box opens a normal macOS file picker. You can also drag a file from Finder and drop it anywhere on the window.

For a screenshot straight into a chat, press Control-Shift-Cmd-4, drag the area, click into the message box, and press Cmd-V. The shot never lands on disk. Without Control it saves to your Desktop instead, and you can drag the file or its corner preview onto the window.

### Changing the colours and the frame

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

### How it works underneath

One file, four pieces.

- **ShellView** is an `NSView` that draws the whole frame in `draw`: a rounded rect filled with paper and stroked with the border colour, then three rounded bars of the accent colour stacked at the top, each narrower and brighter than the last, which is what makes the line look like it fades at both ends. A `glow` value from 0 to 1 lifts their alpha, and that is the unread pulse.
- **The window** is a plain `NSWindow` with `.floating` level, `canJoinAllSpaces` and `fullScreenAuxiliary` collection behaviour, a transparent title bar, and its three traffic lights hidden. Show and hide animate `alphaValue` and the frame origin.
- **The web view** is a `WKWebView` on the default data store, inset 9pt from the frame with a 14pt corner radius of its own. It handles two things the page needs: `runOpenPanelWith` for the paperclip, which opens an `NSOpenPanel` as a sheet, and an Edit menu in `buildMenu`, without which macOS swallows Cmd-V and beeps.
- **The hotkey** is Carbon's `RegisterEventHotKey`, the only API that gives a global shortcut without accessibility permissions. Esc is a local key monitor, so it only works while the panel is frontmost. Unread state is polled every 2 seconds from `webView.title`, which Telegram Web prefixes with the count as in `(3) Telegram`.

No analytics, no telemetry, no background network traffic of its own. The only connections are the ones Telegram Web makes. It stores no credentials: the Telegram session lives in the WebKit cookie store, the same place Safari would keep it.

### Troubleshooting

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

### Removing the Rust build

1. Quit from the tray icon.
2. Delete the folder you cloned. If you copied `telegram-float.exe` somewhere, delete that too.
3. Optional, if you also want the saved Telegram session gone: sign out inside the panel (Settings, Devices, Terminate), then delete the webview data folder Tauri made for it. It is named `com.sanskarkharya.telegramfloat` and lives under your local app data: `%LOCALAPPDATA%` on Windows, `~/Library/WebKit/` on macOS.

### Removing the macOS app

1. Quit from the menu bar icon, or press Cmd-Q while the panel has focus.
2. Delete the folder you cloned or built it in. Nothing was installed anywhere else.
3. Optional, if you also want the saved login and window position gone:

```bash
rm -f ~/Library/Preferences/local.sanskar.telegramfloat.plist
rm -rf ~/Library/WebKit/local.sanskar.telegramfloat
```

Signing out inside Telegram Web (Settings, Devices, Terminate) ends the session there too. Deleting the app does not sign you out on your phone or on any other device.

## State of the project

### The Swift build

Early, and honest about it.

- The source has been built and run on one Mac, on one macOS version. It has not been tried on other machines or other releases, and there are no tests.
- Treat it as a starting point. Small things may need fixing on your setup.
- It is ad-hoc signed rather than notarized, because notarizing needs a paid Apple developer account. Building it yourself is the supported path.
- Option-Space is taken from every other app while this runs.
- It is a web view, so anything Telegram Web changes appears here without a rebuild, including things that break the unread pulse.

Bug reports and patches are welcome through issues and pull requests.

### The Rust build

Early in a different way: it has never been run.

- It compiles on Windows and macOS in CI. No one has launched it, signed in, or used it, because there is no Windows machine here and no display on the macOS builder.
- No installer, no code signing, no notarizing. The artifact from Actions is an unsigned `.exe` (or a bare binary on macOS) that SmartScreen will warn about.
- `Alt+Space` is taken from every other app while it runs, and on Windows it also fights the system window menu, so `TELEGRAM_FLOAT_HOTKEY` exists.
- It is a webview, so anything Telegram Web changes shows up here without a rebuild, including things that break the frame.

## Files

| File | What it is |
| --- | --- |
| `TelegramFloat.swift` | The macOS app: window, frame, menu, hotkey, file picker, unread pulse |
| `build.sh` | Builds and signs `TelegramFloat.app` from the Swift source |
| `rust/src/main.rs` | The Rust app: window, style shim, hotkey, tray |
| `rust/Cargo.toml` | Its dependencies: Tauri 2 and the global-shortcut plugin |
| `rust/tauri.conf.json` | App identity, window defaults, icon list |
| `rust/ui/index.html` | The page shown if Telegram Web cannot load |
| `rust/icons/` | App icon and tray icon |
| `.github/workflows/build.yml` | Builds the Rust app on Windows and macOS on every push |
| `docs/repo_hero.png` | The panel floating over a desktop, used at the top of this page |
| `docs/repo_menubar.png` | The macOS menu bar icon and its menu |
| `LICENSE` | MIT |

## Version

**0.1, the Rust build**: the first cross-platform cut. One floating window, hotkey, tray, and the frame as an injected style shim. Compiled on Windows and macOS in CI, not yet run by anyone.

**1.1, the Swift build** adds the two things that made 1.0 feel broken: an Edit menu, so Cmd-V reaches the page instead of being swallowed with a beep, and a file picker behind the paperclip, so clicking it opens a panel.

**1.0** was the first build: floating frame, hotkey, menu bar item, unread pulse.

## License

MIT. See `LICENSE`.

Not affiliated with, endorsed by, or connected to Telegram Messenger LLP. "Telegram" is used only to describe what this window displays.
