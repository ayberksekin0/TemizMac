import AppKit
import Carbon.HIToolbox
import SwiftUI

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

final class NonActivatingOverlayPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
}

struct PreLockCountdownBannerView: View {
    @ObservedObject var blocker: InputBlocker
    var onCancel: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.mint)

                Text("Şeffaf Kilit")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("\(blocker.preLockCountdownSeconds) sn")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Color.mint))

                Text("sonra devreye girecek")
                    .font(.system(size: 12.5, weight: .medium, design: .rounded))
                    .foregroundColor(.white.opacity(0.82))
            }

            Button(action: onCancel) {
                Text("İptal")
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill(Color.white.opacity(0.16))
                            .overlay(
                                Capsule()
                                    .stroke(Color.white.opacity(0.25), lineWidth: 1)
                            )
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(Color(red: 0.05, green: 0.07, blue: 0.11).opacity(0.92))
                .overlay(
                    Capsule()
                        .stroke(Color.mint.opacity(0.55), lineWidth: 1.2)
                )
                .shadow(color: Color.black.opacity(0.35), radius: 10, y: 4)
        )
        .padding(12)
    }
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
    private var overlayWindows: [NSWindow] = []
    private var countdownPanel: NonActivatingOverlayPanel?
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
                self.hidePreLockCountdownBanner()
                self.showOverlayWindows()
            } else {
                self.hideOverlayWindows()
            }
        }

        blocker.onPreLockCountdownChanged = { [weak self] countingDown in
            guard let self = self else { return }
            if countingDown {
                // Immediately hide TemizMac settings window so user can freely open/fullscreen their video or app
                self.mainWindow?.orderOut(nil)
                self.showPreLockCountdownBanner()
            } else {
                self.hidePreLockCountdownBanner()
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
        if !blocker.isLocked && !blocker.isCountingDownToLock {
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

    // MARK: - Floating Pre-Lock Countdown Banner (Non-Activating)

    private func showPreLockCountdownBanner() {
        hidePreLockCountdownBanner()

        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }

        let bannerView = PreLockCountdownBannerView(blocker: blocker) { [weak self] in
            self?.blocker.cancelPreLockCountdown()
            self?.showMainWindow()
        }
        let hostingView = NSHostingView(rootView: bannerView)
        hostingView.wantsLayer = true
        hostingView.layer?.backgroundColor = NSColor.clear.cgColor

        let panelSize = NSSize(width: 440, height: 68)
        let originX = screen.frame.midX - panelSize.width / 2.0
        let originY = screen.visibleFrame.maxY - panelSize.height - 8.0
        let panelFrame = NSRect(origin: NSPoint(x: originX, y: originY), size: panelSize)

        let panel = NonActivatingOverlayPanel(
            contentRect: panelFrame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.setFrame(panelFrame, display: true)
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [
            .canJoinAllSpaces,
            .fullScreenAuxiliary,
            .stationary,
            .ignoresCycle
        ]
        panel.isReleasedWhenClosed = false
        panel.contentView = hostingView
        panel.orderFrontRegardless()
        self.countdownPanel = panel
    }

    private func hidePreLockCountdownBanner() {
        countdownPanel?.orderOut(nil)
        countdownPanel?.close()
        countdownPanel = nil
    }

    // MARK: - Full-Screen Overlay Windows (Opaque or Transparent)

    private func showOverlayWindows() {
        hideOverlayWindows()

        let isTransparent = (blocker.screenMode == .transparentLock)

        if isTransparent && (mainWindow?.isVisible ?? false) {
            mainWindow?.orderOut(nil)
        }

        let screens = NSScreen.screens
        let primaryScreen = NSScreen.main ?? screens.first

        for screen in screens {
            let isPrimary = (screen == primaryScreen)
            let overlayView = CleaningOverlayView(blocker: blocker, isPrimaryScreen: isPrimary)
            let rect = NSRect(origin: .zero, size: screen.frame.size)

            if isTransparent {
                // Non-activating click-through panel so fullscreen video / active app never loses focus or switches Space!
                let hostingView = NSHostingView(rootView: overlayView)
                hostingView.frame = rect
                hostingView.autoresizingMask = [.width, .height]
                hostingView.wantsLayer = true
                hostingView.layer?.backgroundColor = NSColor.clear.cgColor

                let panel = NonActivatingOverlayPanel(
                    contentRect: screen.frame,
                    styleMask: [.borderless, .nonactivatingPanel],
                    backing: .buffered,
                    defer: false
                )
                panel.setFrame(screen.frame, display: true)
                panel.backgroundColor = .clear
                panel.isOpaque = false
                panel.hasShadow = false
                panel.hidesOnDeactivate = false
                panel.ignoresMouseEvents = true
                panel.level = .screenSaver
                panel.collectionBehavior = [
                    .canJoinAllSpaces,
                    .fullScreenAuxiliary,
                    .stationary,
                    .ignoresCycle
                ]
                panel.isReleasedWhenClosed = false
                panel.contentView = hostingView
                panel.orderFrontRegardless()
                overlayWindows.append(panel)
            } else {
                let containerView = TrackpadTouchCaptureView(frame: rect)
                let hostingView = NSHostingView(rootView: overlayView)
                hostingView.frame = rect
                hostingView.autoresizingMask = [.width, .height]
                containerView.addSubview(hostingView)

                let window = OverlayWindow(
                    contentRect: screen.frame,
                    styleMask: [.borderless],
                    backing: .buffered,
                    defer: false
                )
                window.setFrame(screen.frame, display: true)
                window.backgroundColor = .black
                window.isOpaque = true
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
        }

        if !isTransparent {
            NSApp.activate(ignoringOtherApps: true)
            overlayWindows.first?.makeKeyAndOrderFront(nil)
        }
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
