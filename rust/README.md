# TelegramFloat, the Rust build

The cross-platform build of TelegramFloat: a Tauri 2 app that puts Telegram Web in a small always-on-top window, with a hotkey, a tray icon, and the same paper and violet frame as the macOS build.

Full guide, including what is different from the Swift build: the [README at the root of the repo](../README.md).

## Run it

```bash
cargo run --release
```

Rust 1.77 or newer. On Windows you also need the Visual Studio C++ build tools that rustup offers to install, and the WebView2 runtime, which Windows 11 and almost every Windows 10 machine already has. No Node, no npm, no Tauri CLI.

## Use it

| Keys | What it does |
| --- | --- |
| `Alt+Space` | Show or hide the panel from any app |
| `Esc` | Hide it, while the panel has focus |

The tray icon holds Show / hide, Reload Telegram and Quit.

Set `TELEGRAM_FLOAT_HOTKEY` before launching to use a different combination, for example `set TELEGRAM_FLOAT_HOTKEY=Ctrl+Alt+T` on Windows or `TELEGRAM_FLOAT_HOTKEY=Ctrl+Alt+T ./telegram-float` on macOS.

## Files

| File | What it is |
| --- | --- |
| `src/main.rs` | The whole app: window, style shim, hotkey, tray |
| `tauri.conf.json` | App identity, icon list, window defaults |
| `ui/index.html` | The page shown if Telegram Web cannot load |
| `icons/` | App icon and tray icon |

## State

It compiles on GitHub's Windows and macOS runners (`.github/workflows/build.yml`). It has not been run by a human yet, so treat it as a first cut.

MIT. Unofficial, not affiliated with Telegram.
