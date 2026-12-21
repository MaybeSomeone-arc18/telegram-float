#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

//! TelegramFloat, the Rust build.
//!
//! One window, always on top, showing Telegram Web in the system webview. A
//! global hotkey shows and hides it, and a tray icon holds the rest. The paper
//! and violet frame is painted by a style shim injected into the page, because
//! on Windows the webview cannot be inset inside a native shell the way the
//! macOS Swift build does it.

use tauri::menu::{Menu, MenuItem};
use tauri::tray::TrayIconBuilder;
use tauri::{AppHandle, Manager, WebviewUrl, WebviewWindowBuilder};
use tauri_plugin_global_shortcut::{GlobalShortcutExt, Shortcut, ShortcutState};

/// The page it shows. Telegram Web has two clients; this is the one the macOS
/// build uses too.
const START_URL: &str = "https://web.telegram.org/k/";

/// The shim asks for a window hide by navigating to this page with this query
/// string. The navigation is cancelled and never loads.
const HIDE_MARKER: &str = "tgfloat=hide";

/// Alt+Space, same as the macOS build's Option-Space. Override it with the
/// TELEGRAM_FLOAT_HOTKEY environment variable.
const DEFAULT_HOTKEY: &str = "Alt+Space";

/// Injected at document start on every page load: the paper and violet frame,
/// and Escape to hide the panel.
const SHIM: &str = r##"
(function () {
  var FRAME = 'tgfloat-frame';
  var ACCENT = 'tgfloat-accent';
  var css = [
    'html, body { background-color: #FAF7F1 !important; }',
    '#' + FRAME + ' { position: fixed; inset: 0; z-index: 2147483647; pointer-events: none;',
    '  border: 9px solid #FAF7F1; border-radius: 18px;',
    '  box-shadow: inset 0 0 0 1px #E7E1D5; }',
    '#' + ACCENT + ' { position: fixed; top: 0; left: 8%; right: 8%; height: 2px; z-index: 2147483647;',
    '  pointer-events: none; border-radius: 1px;',
    '  background: linear-gradient(90deg, rgba(108,92,231,0), rgba(108,92,231,0.75), rgba(108,92,231,0)); }'
  ].join('\n');

  function paint() {
    if (!document.body) {
      return;
    }
    if (!document.getElementById(FRAME + '-style')) {
      var style = document.createElement('style');
      style.id = FRAME + '-style';
      style.textContent = css;
      (document.head || document.documentElement).appendChild(style);
    }
    if (!document.getElementById(FRAME)) {
      var frame = document.createElement('div');
      frame.id = FRAME;
      document.body.appendChild(frame);
      var accent = document.createElement('div');
      accent.id = ACCENT;
      document.body.appendChild(accent);
    }
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', paint);
  } else {
    paint();
  }

  document.addEventListener('keydown', function (event) {
    if (event.key === 'Escape' && !event.defaultPrevented) {
      event.preventDefault();
      window.location.href = 'https://web.telegram.org/k/?tgfloat=hide';
    }
  }, true);
})();
"##;

fn main() {
    tauri::Builder::default()
        .plugin(
            tauri_plugin_global_shortcut::Builder::new()
                .with_handler(|app, _shortcut, event| {
                    if event.state() == ShortcutState::Pressed {
                        toggle(app);
                    }
                })
                .build(),
        )
        .setup(|app| {
            let handle = app.handle().clone();
            build_window(&handle)?;
            build_tray(&handle)?;

            let hotkey = std::env::var("TELEGRAM_FLOAT_HOTKEY")
                .ok()
                .map(|value| value.trim().to_string())
                .filter(|value| !value.is_empty())
                .unwrap_or_else(|| DEFAULT_HOTKEY.to_string());

            match hotkey.parse::<Shortcut>() {
                Ok(shortcut) => {
                    if let Err(error) = app.global_shortcut().register(shortcut) {
                        eprintln!(
                            "telegram-float: could not register {hotkey} ({error}). Another app may own it; use the tray menu or set TELEGRAM_FLOAT_HOTKEY."
                        );
                    }
                }
                Err(error) => eprintln!(
                    "telegram-float: {hotkey} is not a shortcut I understand ({error}). Use the tray menu or set TELEGRAM_FLOAT_HOTKEY."
                ),
            }

            #[cfg(target_os = "macos")]
            let _ = app.set_activation_policy(tauri::ActivationPolicy::Accessory);

            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("telegram-float failed to start");
}

fn build_window(app: &AppHandle) -> tauri::Result<()> {
    let navigator = app.clone();

    WebviewWindowBuilder::new(
        app,
        "main",
        WebviewUrl::External(START_URL.parse().expect("start url is valid")),
    )
    .title("Telegram")
    .inner_size(420.0, 720.0)
    .min_inner_size(320.0, 460.0)
    .always_on_top(true)
    .resizable(true)
    .initialization_script(SHIM)
    .on_navigation(move |url| {
        let wants_hide = url
            .query()
            .map(|query| query.contains(HIDE_MARKER))
            .unwrap_or(false);

        if wants_hide {
            let app = navigator.clone();
            // Hiding from inside the navigation callback would block on the
            // event loop, so hand it to a thread of its own.
            std::thread::spawn(move || hide(&app));
            return false;
        }

        true
    })
    .build()?;

    Ok(())
}

fn build_tray(app: &AppHandle) -> tauri::Result<()> {
    let toggle_item = MenuItem::with_id(app, "toggle", "Show / hide", true, None::<&str>)?;
    let reload_item = MenuItem::with_id(app, "reload", "Reload Telegram", true, None::<&str>)?;
    let quit_item = MenuItem::with_id(app, "quit", "Quit", true, None::<&str>)?;
    let menu = Menu::with_items(app, &[&toggle_item, &reload_item, &quit_item])?;

    let mut builder = TrayIconBuilder::new()
        .tooltip("Telegram Float")
        .menu(&menu)
        .on_menu_event(|app, event| match event.id().as_ref() {
            "toggle" => toggle(app),
            "reload" => {
                if let Some(window) = app.get_webview_window("main") {
                    let _ = window.eval("window.location.reload()");
                }
            }
            "quit" => app.exit(0),
            _ => {}
        });

    if let Ok(icon) = tauri::image::Image::from_bytes(include_bytes!("../icons/tray.png")) {
        builder = builder.icon(icon);
    } else if let Some(icon) = app.default_window_icon() {
        builder = builder.icon(icon.clone());
    }

    builder.build(app)?;

    Ok(())
}

fn toggle(app: &AppHandle) {
    if let Some(window) = app.get_webview_window("main") {
        if window.is_visible().unwrap_or(false) {
            let _ = window.hide();
        } else {
            let _ = window.show();
            let _ = window.set_focus();
        }
    }
}

fn hide(app: &AppHandle) {
    if let Some(window) = app.get_webview_window("main") {
        let _ = window.hide();
    }
}
