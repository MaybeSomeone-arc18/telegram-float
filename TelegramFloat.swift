//  TelegramFloat
//  A small always-on-top Telegram panel with Sanskar's paper/violet frame.
//  Build: ./build.sh      Run: open TelegramFloat.app      Toggle: ⌥Space

import Cocoa
import WebKit
import QuartzCore
import Carbon.HIToolbox

// MARK: - Palette

enum Palette {
    static let paper  = NSColor(srgbRed: 0.980, green: 0.969, blue: 0.945, alpha: 1) // #FAF7F1
    static let border = NSColor(srgbRed: 0.906, green: 0.882, blue: 0.835, alpha: 1) // #E7E1D5
    static let accent = NSColor(srgbRed: 0.424, green: 0.361, blue: 0.906, alpha: 1) // #6C5CE7
}

// MARK: - Shell

/// The frame: warm paper, hairline border, and one accent line across the top
/// that fades at both ends and brightens when something is waiting.
final class ShellView: NSView {

    /// 0 = still, 1 = brightest. Driven by the unread pulse.
    var glow: CGFloat = 0 { didSet { needsDisplay = true } }

    override var isFlipped: Bool { true }

    override func draw(_ dirtyRect: NSRect) {
        let r = bounds.insetBy(dx: 0.5, dy: 0.5)
        let shell = NSBezierPath(roundedRect: r, xRadius: 22, yRadius: 22)
        Palette.paper.setFill()
        shell.fill()
        Palette.border.setStroke()
        shell.lineWidth = 1
        shell.stroke()

        let midX = bounds.midX
        let y: CGFloat = 1.0

        func segment(halfWidth: CGFloat, alpha: CGFloat) {
            let rect = NSRect(x: midX - halfWidth, y: y, width: halfWidth * 2, height: 2)
            let p = NSBezierPath(roundedRect: rect, xRadius: 1, yRadius: 1)
            Palette.accent.withAlphaComponent(alpha).setFill()
            p.fill()
        }

        segment(halfWidth: bounds.width * 0.42, alpha: 0.09 + 0.09 * glow)
        segment(halfWidth: bounds.width * 0.24, alpha: 0.20 + 0.28 * glow)
        segment(halfWidth: bounds.width * 0.10, alpha: 0.42 + 0.58 * glow)
    }
}

// MARK: - App

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate, WKUIDelegate, WKNavigationDelegate {

    var window: NSWindow!
    var shell: ShellView!
    var webView: WKWebView!
    var statusItem: NSStatusItem!
    var hotKeyRef: EventHotKeyRef?

    private var unreadTimer: Timer?
    private var pulseTimer: Timer?
    private var phase: Double = 0
    private var isUnread = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        buildMenu()
        buildWindow()
        buildStatusItem()
        registerHotKey()
        installEscapeMonitor()
        showWindow()
        startUnreadPolling()
    }

    // MARK: Window

    func buildWindow() {
        var rect = NSRect(x: 0, y: 0, width: 400, height: 620)
        if let saved = UserDefaults.standard.string(forKey: "windowFrame") {
            let restored = NSRectFromString(saved)
            if restored.width > 280 && restored.height > 360 { rect = restored }
        } else if let screen = NSScreen.main {
            rect.origin = NSPoint(x: screen.visibleFrame.maxX - rect.width - 24,
                                  y: screen.visibleFrame.minY + 40)
        }

        window = NSWindow(contentRect: rect,
                          styleMask: [.titled, .resizable, .closable, .fullSizeContentView],
                          backing: .buffered,
                          defer: false)
        window.title = "Instinct"
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.level = .floating
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isReleasedWhenClosed = false
        window.minSize = NSSize(width: 320, height: 420)
        window.delegate = self

        window.standardWindowButton(.closeButton)?.isHidden = true
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true

        shell = ShellView(frame: rect)
        window.contentView = shell

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.preferences.isElementFullscreenEnabled = true

        webView = WKWebView(frame: .zero, configuration: config)
        webView.uiDelegate = self
        webView.navigationDelegate = self
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.wantsLayer = true
        webView.layer?.cornerRadius = 14
        webView.layer?.masksToBounds = true
        shell.addSubview(webView)

        NSLayoutConstraint.activate([
            webView.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 9),
            webView.trailingAnchor.constraint(equalTo: shell.trailingAnchor, constant: -9),
            webView.bottomAnchor.constraint(equalTo: shell.bottomAnchor, constant: -9),
            webView.topAnchor.constraint(equalTo: shell.topAnchor, constant: 15)
        ])

        if let url = URL(string: "https://web.telegram.org/k/") {
            webView.load(URLRequest(url: url))
        }
    }

    // MARK: Menu

    /// Without a real Edit menu, Command-V never reaches the page and macOS just beeps.
    func buildMenu() {
        let main = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "Hide Instinct", action: #selector(toggle), keyEquivalent: "")
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(withTitle: "Quit Instinct", action: #selector(quit), keyEquivalent: "q")
        appItem.submenu = appMenu
        main.addItem(appItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(NSMenuItem.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        main.addItem(editItem)

        NSApp.mainMenu = main
    }

    // MARK: File picker

    /// The paperclip in Telegram Web asks the page for a file chooser. Without this
    /// the request has nowhere to go and nothing happens.
    func webView(_ webView: WKWebView,
                 runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo,
                 completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.level = .floating

        let done: (NSApplication.ModalResponse) -> Void = { response in
            if response == .OK {
                completionHandler(panel.urls)
            } else {
                completionHandler(nil)
            }
        }

        if window.isVisible {
            panel.beginSheetModal(for: window, completionHandler: done)
        } else {
            panel.begin(completionHandler: done)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        window.makeFirstResponder(webView)
    }

    // MARK: Status item

    func buildStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "bubble.left.and.bubble.right",
                                   accessibilityDescription: "Instinct")
            if button.image == nil { button.title = "I" }
        }
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Show or hide   (⌥Space)", action: #selector(toggle), keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: "Reload", action: #selector(reload), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(quit), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    // MARK: Hotkey

    func registerHotKey() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))
        let selfPtr = UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque())

        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData -> OSStatus in
            guard let userData = userData else { return noErr }
            let delegate = Unmanaged<AppDelegate>.fromOpaque(userData).takeUnretainedValue()
            DispatchQueue.main.async { delegate.toggle() }
            return noErr
        }, 1, &eventType, selfPtr, nil)

        let hotKeyID = EventHotKeyID(signature: OSType(0x494E5354), id: 1)
        RegisterEventHotKey(UInt32(kVK_Space), UInt32(optionKey), hotKeyID,
                            GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    func installEscapeMonitor() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            if event.keyCode == 53 { self?.hideWindow(); return nil }
            return event
        }
    }

    // MARK: Show / hide

    @objc func toggle() {
        if window.isVisible && window.alphaValue > 0.5 { hideWindow() } else { showWindow() }
    }

    func showWindow() {
        if !window.isVisible {
            let target = window.frame
            var start = target
            start.origin.y -= 6
            window.setFrame(start, display: false)
            window.alphaValue = 0
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            window.makeFirstResponder(webView)
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.18
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                window.animator().alphaValue = 1
                window.animator().setFrame(target, display: true)
            }, completionHandler: nil)
        } else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            window.makeFirstResponder(webView)
        }
    }

    func hideWindow() {
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = 0.12
            window.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            guard let self = self else { return }
            self.window.orderOut(nil)
            self.window.alphaValue = 1
        })
    }

    @objc func reload() {
        webView.reload()
        showWindow()
    }

    @objc func quit() {
        NSApp.terminate(nil)
    }

    // MARK: Unread pulse

    /// web.telegram.org puts the unread count in the page title, e.g. "(3) Telegram".
    func startUnreadPolling() {
        unreadTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            let title = self.webView.title ?? ""
            let unread = title.hasPrefix("(")
            if unread != self.isUnread {
                self.isUnread = unread
                if unread { self.startPulse() } else { self.stopPulse() }
            }
        }
    }

    func startPulse() {
        guard pulseTimer == nil else { return }
        pulseTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            self.phase += 0.05
            let v = (sin(self.phase * 2.2) + 1) / 2
            self.shell.glow = CGFloat(v)
        }
    }

    func stopPulse() {
        pulseTimer?.invalidate()
        pulseTimer = nil
        phase = 0
        shell.glow = 0
    }

    // MARK: Frame persistence

    func windowDidMove(_ notification: Notification) { saveFrame() }
    func windowDidResize(_ notification: Notification) { saveFrame() }

    func saveFrame() {
        UserDefaults.standard.set(NSStringFromRect(window.frame), forKey: "windowFrame")
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
