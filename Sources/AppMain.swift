import AppKit
import Carbon.HIToolbox
import SwiftUI

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class TrackpadTouchCaptureView: NSView {
    override var acceptsFirstResponder: Bool { true }

    override func hitTest(_ point: NSPoint) -> NSView? {
        return frame.contains(point) ? self : nil
    }

    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        allowedTouchTypes = [.indirect]
        wantsRestingTouches = true
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        allowedTouchTypes = [.indirect]
        wantsRestingTouches = true
    }

    override func touchesBegan(with event: NSEvent) {
        InputBlocker.shared.handleHardwareTrackpadTouches(event)
    }

    override func touchesMoved(with event: NSEvent) {
        InputBlocker.shared.handleHardwareTrackpadTouches(event)
    }

    override func touchesEnded(with event: NSEvent) {
        InputBlocker.shared.handleHardwareTrackpadTouches(event)
    }

    override func touchesCancelled(with event: NSEvent) {
        InputBlocker.shared.handleHardwareTrackpadTouches(event)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let blocker = InputBlocker.shared
    private var mainWindow: NSWindow?
    private var statusItem: NSStatusItem?
    private var reminderMenuHeaderItem: NSMenuItem?
    private var overlayWindows: [OverlayWindow] = []
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)

        setupMainMenu()
        setupStatusBarItem()
        setupMainWindow()
        registerGlobalHotKey()

        blocker.onLockStateChanged = { [weak self] locked in
            guard let self = self else { return }
            if locked {
                self.showOverlayWindows()
            } else {
                self.hideOverlayWindows()
            }
        }

        blocker.onReminderStatusChanged = { [weak self] in
            self?.refreshStatusBarBadgeAndTitle()
        }
        refreshStatusBarBadgeAndTitle()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleScreenParametersChanged),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !blocker.isLocked {
            showMainWindow()
        }
        return true
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        blocker.stopCleaningModeImmediate()
        if let hotKeyRef = hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
        }
    }

    // MARK: - Main Window

    private func setupMainWindow() {
        let contentView = MainWindowView(blocker: blocker)
        let hostingController = NSHostingController(rootView: contentView)

        let window = NSWindow(contentViewController: hostingController)
        window.title = "TemizMac"
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(calibratedRed: 0.05, green: 0.07, blue: 0.11, alpha: 1.0)
        window.appearance = NSAppearance(named: .darkAqua)
        window.isReleasedWhenClosed = false
        window.center()
        window.makeKeyAndOrderFront(nil)
        self.mainWindow = window
    }

    @objc func showMainWindow() {
        guard !blocker.isLocked else { return }
        if mainWindow == nil {
            setupMainWindow()
        }
        blocker.refreshReminderState()
        mainWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    // MARK: - Menu Bar Item

    private func setupStatusBarItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        let menu = NSMenu()

        let statusHeader = NSMenuItem(title: blocker.lastCleanedSummary, action: nil, keyEquivalent: "")
        statusHeader.isEnabled = false
        menu.addItem(statusHeader)
        self.reminderMenuHeaderItem = statusHeader

        menu.addItem(.separator())

        let startCleanItem = NSMenuItem(
            title: "Temizlik Modunu Başlat (Klavye Haritası)",
            action: #selector(startKeyboardMapFromMenu),
            keyEquivalent: "l"
        )
        startCleanItem.keyEquivalentModifierMask = [.control, .option, .command]
        startCleanItem.target = self
        menu.addItem(startCleanItem)

        let startLightItem = NSMenuItem(
            title: "Ekran Kontrol Işığını Başlat (Siyah/Beyaz/Gri)",
            action: #selector(startInspectionLightFromMenu),
            keyEquivalent: ""
        )
        startLightItem.target = self
        menu.addItem(startLightItem)

        let startTransparentItem = NSMenuItem(
            title: "Şeffaf Kilidi Başlat (Kedi / Çocuk / Film Modu)",
            action: #selector(startTransparentLockFromMenu),
            keyEquivalent: ""
        )
        startTransparentItem.target = self
        menu.addItem(startTransparentItem)

        menu.addItem(.separator())

        let openItem = NSMenuItem(
            title: "TemizMac Penceresini Aç",
            action: #selector(showMainWindow),
            keyEquivalent: ""
        )
        openItem.target = self
        menu.addItem(openItem)

        menu.addItem(.separator())

        let quitItem = NSMenuItem(
            title: "TemizMac'ten Çık",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)

        item.menu = menu
        self.statusItem = item
        refreshStatusBarBadgeAndTitle()
    }

    private func refreshStatusBarBadgeAndTitle() {
        reminderMenuHeaderItem?.title = blocker.isCleaningOverdue
            ? "⏰ \(blocker.lastCleanedSummary)"
            : "✨ \(blocker.lastCleanedSummary)"

        guard let button = statusItem?.button else { return }
        if let img = NSImage(systemSymbolName: "sparkles", accessibilityDescription: "TemizMac") {
            img.isTemplate = true
            button.image = img
            button.imagePosition = .imageLeading
            button.title = blocker.isCleaningOverdue ? "•" : ""
        } else {
            button.title = blocker.isCleaningOverdue ? "✨•" : "✨"
        }
        button.toolTip = "TemizMac — \(blocker.lastCleanedSummary)"
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "Temizlik Modunu Başlat",
            action: #selector(startCurrentModeFromMenu),
            keyEquivalent: "l"
        ).keyEquivalentModifierMask = [.control, .option, .command]

        appMenu.addItem(.separator())

        let closeItem = NSMenuItem(
            title: "Pencereyi Kapat",
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        appMenu.addItem(closeItem)

        appMenu.addItem(.separator())

        appMenu.addItem(
            withTitle: "TemizMac'ten Çık",
            action: #selector(quitApp),
            keyEquivalent: "q"
        )

        appMenuItem.submenu = appMenu
        NSApp.mainMenu = mainMenu
    }

    @objc private func startCurrentModeFromMenu() {
        blocker.startCleaningMode()
    }

    @objc private func startKeyboardMapFromMenu() {
        blocker.startCleaningMode(overrideMode: .keyboardMap)
    }

    @objc private func startInspectionLightFromMenu() {
        blocker.startCleaningMode(overrideMode: .inspectionLight)
    }

    @objc private func startTransparentLockFromMenu() {
        blocker.startCleaningMode(overrideMode: .transparentLock)
    }

    @objc private func quitApp() {
        blocker.stopCleaningModeImmediate()
        NSApp.terminate(nil)
    }

    // MARK: - Full-Screen Overlay Windows (Opaque or Transparent)

    private func showOverlayWindows() {
        hideOverlayWindows()

        let isTransparent = (blocker.screenMode == .transparentLock)

        // Hide TemizMac's own settings window during Transparent Lock so user sees their video/work cleanly
        let wasMainWindowVisible = mainWindow?.isVisible ?? false
        if isTransparent && wasMainWindowVisible {
            mainWindow?.orderOut(nil)
        }

        let screens = NSScreen.screens
        let primaryScreen = NSScreen.main ?? screens.first

        for screen in screens {
            let isPrimary = (screen == primaryScreen)
            let overlayView = CleaningOverlayView(blocker: blocker, isPrimaryScreen: isPrimary)
            let rect = NSRect(origin: .zero, size: screen.frame.size)

            let containerView = TrackpadTouchCaptureView(frame: rect)
            let hostingView = NSHostingView(rootView: overlayView)
            hostingView.frame = rect
            hostingView.autoresizingMask = [.width, .height]
            if isTransparent {
                containerView.wantsLayer = true
                containerView.layer?.backgroundColor = NSColor.clear.cgColor
                hostingView.wantsLayer = true
                hostingView.layer?.backgroundColor = NSColor.clear.cgColor
            }
            containerView.addSubview(hostingView)

            let window = OverlayWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false
            )
            window.setFrame(screen.frame, display: true)
            window.backgroundColor = isTransparent ? .clear : .black
            window.isOpaque = !isTransparent
            window.hasShadow = false
            window.level = .screenSaver
            window.collectionBehavior = [
                .canJoinAllSpaces,
                .fullScreenAuxiliary,
                .stationary,
                .ignoresCycle
            ]
            window.isReleasedWhenClosed = false
            window.contentView = containerView

            if isPrimary {
                window.makeKeyAndOrderFront(nil)
                window.makeFirstResponder(containerView)
            } else {
                window.orderFrontRegardless()
            }

            overlayWindows.append(window)
        }

        NSApp.activate(ignoringOtherApps: true)
        overlayWindows.first?.makeKeyAndOrderFront(nil)
    }

    private func hideOverlayWindows() {
        for win in overlayWindows {
            win.orderOut(nil)
            win.close()
        }
        overlayWindows.removeAll()
    }

    @objc private func handleScreenParametersChanged() {
        if blocker.isLocked {
            showOverlayWindows()
        }
    }

    // MARK: - Global Hotkey (Ctrl + Option + Cmd + L)

    private func registerGlobalHotKey() {
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let handler: EventHandlerUPP = { _, _, _ in
            DispatchQueue.main.async {
                if !InputBlocker.shared.isLocked {
                    InputBlocker.shared.startCleaningMode()
                }
            }
            return noErr
        }

        InstallEventHandler(
            GetApplicationEventTarget(),
            handler,
            1,
            &eventType,
            nil,
            &eventHandlerRef
        )

        let hotKeyID = EventHotKeyID(signature: OSType(0x544D5A43), id: 1)
        let modifiers = UInt32(cmdKey | optionKey | controlKey)
        let keyCodeL: UInt32 = 37

        RegisterEventHotKey(
            keyCodeL,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )
    }
}

@main
struct TemizMacMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}
