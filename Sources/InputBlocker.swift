import AppKit
import ApplicationServices
import Combine
import Foundation
import IOKit
import IOKit.hid
import IOKit.hidsystem

// MARK: - Touch ID Capacitive Sensor Monitor (libIOReport Mesa Interrupts)

private final class TouchIDMesaMonitor {
    private typealias CopyGroupFn = @convention(c) (
        CFString?, CFString?, UInt64, UInt64, UInt64
    ) -> Unmanaged<CFMutableDictionary>?

    private typealias CreateSubFn = @convention(c) (
        UnsafeRawPointer?,
        CFMutableDictionary,
        UnsafeMutablePointer<Unmanaged<CFMutableDictionary>?>?,
        UInt64,
        UnsafeMutablePointer<Unmanaged<CFError>?>?
    ) -> UnsafeRawPointer?

    private typealias CreateSamplesFn = @convention(c) (
        UnsafeRawPointer?,
        CFMutableDictionary,
        UnsafeMutablePointer<Unmanaged<CFError>?>?
    ) -> Unmanaged<CFDictionary>?

    private typealias GetNameFn = @convention(c) (CFDictionary) -> Unmanaged<CFString>?
    private typealias GetValFn = @convention(c) (CFDictionary, Int32) -> Int64

    private var handle: UnsafeMutableRawPointer?
    private var copyFn: CopyGroupFn?
    private var subFn: CreateSubFn?
    private var sampFn: CreateSamplesFn?
    private var nameFn: GetNameFn?
    private var valFn: GetValFn?

    private var subscription: UnsafeRawPointer?
    private var subscribedChannels: CFMutableDictionary?
    private var baselineInterrupts: Int64?

    init() {
        guard let h = dlopen("/usr/lib/libIOReport.dylib", RTLD_NOW),
              let cAll = dlsym(h, "IOReportCopyChannelsInGroup"),
              let cSub = dlsym(h, "IOReportCreateSubscription"),
              let cSamp = dlsym(h, "IOReportCreateSamples"),
              let gName = dlsym(h, "IOReportChannelGetChannelName"),
              let gVal = dlsym(h, "IOReportSimpleGetIntegerValue") else {
            return
        }
        self.handle = h
        self.copyFn = unsafeBitCast(cAll, to: CopyGroupFn.self)
        self.subFn = unsafeBitCast(cSub, to: CreateSubFn.self)
        self.sampFn = unsafeBitCast(cSamp, to: CreateSamplesFn.self)
        self.nameFn = unsafeBitCast(gName, to: GetNameFn.self)
        self.valFn = unsafeBitCast(gVal, to: GetValFn.self)

        if let channels = copyFn?("Mesa" as CFString, "Mesa Events" as CFString, 0, 0, 0)?.takeRetainedValue() {
            var subbed: Unmanaged<CFMutableDictionary>?
            if let sub = subFn?(nil, channels, &subbed, 0, nil),
               let subDict = subbed?.takeRetainedValue() {
                self.subscription = sub
                self.subscribedChannels = subDict
            }
        }
    }

    func resetBaseline() {
        baselineInterrupts = readTotalInterrupts()
    }

    func hasDetectedTouchSinceBaseline() -> Bool {
        guard let current = readTotalInterrupts() else { return false }
        if let base = baselineInterrupts {
            if current > base {
                baselineInterrupts = current
                return true
            }
            return false
        } else {
            baselineInterrupts = current
            return false
        }
    }

    private func readTotalInterrupts() -> Int64? {
        guard let sub = subscription,
              let subDict = subscribedChannels,
              let sampFn = sampFn,
              let nameFn = nameFn,
              let valFn = valFn,
              let sample = sampFn(sub, subDict, nil)?.takeRetainedValue() as? [String: Any],
              let arr = sample["IOReportChannels"] as? [CFDictionary] else {
            return nil
        }

        for ch in arr {
            if let nm = nameFn(ch)?.takeUnretainedValue() as String?,
               nm == "Total Interrupts" {
                return valFn(ch, 0)
            }
        }
        return nil
    }
}

// MARK: - Domain Enums

enum ScreenMode: String, CaseIterable, Identifiable {
    case keyboardMap = "Klavye Haritası"
    case inspectionLight = "Ekran Kontrol Işığı"
    case transparentLock = "Şeffaf Kilit"

    var id: String { rawValue }

    var subtitle: String {
        switch self {
        case .keyboardMap:
            return "Sildiğiniz tuşlar ve touchpad yeşil yanar"
        case .inspectionLight:
            return "Toz, leke ve ölü piksel için Siyah / Beyaz / Gri"
        case .transparentLock:
            return "Kedi, çocuk & film modu — ekran görünür kalır"
        }
    }

    var iconName: String {
        switch self {
        case .keyboardMap:
            return "keyboard"
        case .inspectionLight:
            return "sun.max.trianglebadge.exclamationmark"
        case .transparentLock:
            return "pawprint.fill"
        }
    }
}

enum InspectionColor: String, CaseIterable, Identifiable {
    case black = "Simsiyah"
    case white = "Parlak Beyaz"
    case gray = "Nötr Gri"

    var id: String { rawValue }

    var purpose: String {
        switch self {
        case .black: return "Toz ve parmak izlerini gösterir"
        case .white: return "Koyu lekeleri ve çizikleri gösterir"
        case .gray: return "Ölü piksel ve bulutlanmayı gösterir"
        }
    }

    var next: InspectionColor {
        switch self {
        case .black: return .white
        case .white: return .gray
        case .gray: return .black
        }
    }

    var isLightBackground: Bool {
        switch self {
        case .black: return false
        case .white, .gray: return true
        }
    }
}

enum AutoUnlockDuration: Int, CaseIterable, Identifiable {
    case oneMin = 60
    case twoMin = 120
    case fiveMin = 300
    case unlimited = 0

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .oneMin: return "1 dk"
        case .twoMin: return "2 dk"
        case .fiveMin: return "5 dk"
        case .unlimited: return "Süresiz"
        }
    }
}

enum TransparentLockDelay: Int, CaseIterable, Identifiable {
    case instant = 0
    case fiveSec = 5
    case tenSec = 10
    case fifteenSec = 15
    case thirtySec = 30

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .instant: return "Hemen"
        case .fiveSec: return "5 sn"
        case .tenSec: return "10 sn"
        case .fifteenSec: return "15 sn"
        case .thirtySec: return "30 sn"
        }
    }
}

enum ReminderInterval: Int, CaseIterable, Identifiable {
    case off = 0
    case weekly = 7
    case biweekly = 14
    case monthly = 30

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .off: return "Kapalı"
        case .weekly: return "7 Gün"
        case .biweekly: return "14 Gün"
        case .monthly: return "30 Gün"
        }
    }
}

enum PhysicalCheckItem: String, CaseIterable, Identifiable {
    case camera = "FaceTime Kamerası"
    case touchID = "Touch ID Sensörü"
    case ports = "MagSafe & USB-C"
    case speakers = "Hoparlör & Menteşe"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .camera: return "web.camera.fill"
        case .touchID: return "touchid"
        case .ports: return "cable.connector.horizontal"
        case .speakers: return "speaker.wave.2.fill"
        }
    }
}

// MARK: - InputBlocker Engine

final class InputBlocker: ObservableObject {
    static let shared = InputBlocker()

    static let trackpadCols: Int = 10
    static let trackpadRows: Int = 6
    static let trackpadTotalZones: Int = 60

    // Synthetic keyCode representing the top-right Touch ID / Lock key
    static let lockButtonKeyCode: Int = 999

    // Strict set of physical modifier virtual keycodes on macOS (prevents keyCode 0 = 'A' phantom hits on flagsChanged!)
    private static let validModifierKeyCodes: Set<Int> = [
        54, 55, 56, 57, 58, 59, 60, 61, 62, 63
    ]

    static let mapKeyCodes: Set<Int> = [
        53, 122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111, lockButtonKeyCode,
        10, 18, 19, 20, 21, 23, 22, 26, 28, 25, 29, 27, 24, 51,
        48, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 33, 30, 42,
        57, 0, 1, 2, 3, 5, 4, 38, 40, 37, 41, 39, 36,
        56, 50, 6, 7, 8, 9, 11, 45, 46, 43, 47, 44, 60,
        63, 59, 58, 55, 49, 54, 61, 123, 126, 125, 124
    ]

    private let defaults = UserDefaults.standard
    private let lastCleanedKey = "temizmac.lastCleanedTimestamp"
    private let reminderDaysKey = "temizmac.reminderIntervalDays"
    private let checkedItemsKey = "temizmac.checkedPhysicalItems"
    private let transparentDelayKey = "temizmac.transparentStartDelaySeconds"
    private static let crashRecoveryFKeyModeKey = "temizmac.crashRecoveryHIDFKeyMode"

    // MARK: - Published UI State
    @Published var isAccessibilityGranted: Bool = AXIsProcessTrusted()
    @Published var isLocked: Bool = false
    @Published var isPreparingLock: Bool = false
    @Published var isCountingDownToLock: Bool = false
    @Published var preLockCountdownSeconds: Int = 0
    @Published var justUnlocked: Bool = false

    @Published var screenMode: ScreenMode = .keyboardMap
    @Published var inspectionColor: InspectionColor = .black
    @Published var autoUnlockDuration: AutoUnlockDuration = .twoMin
    @Published var transparentLockDelay: TransparentLockDelay = .tenSec {
        didSet {
            defaults.set(transparentLockDelay.rawValue, forKey: transparentDelayKey)
        }
    }

    @Published var hoveredMode: ScreenMode? = nil
    @Published var isStartHovered: Bool = false
    @Published var pulseReady: Bool = false

    @Published var unlockHoldProgress: Double = 0.0
    @Published var unlockHoldLabel: String = ""
    @Published var remainingSeconds: Int? = nil

    // Cleaning stats & 1:1 Hardware Trackpad State
    @Published var blockedEventCount: Int = 0
    @Published var cleanedKeyCodes: Set<Int> = []
    @Published var trackpadZonesCleaned: Set<Int> = []
    @Published var activeTrackpadTouches: [CGPoint] = []
    @Published var mouseButtonsCleaned: Bool = false
    @Published var errorMessage: String? = nil

    // Reminder & Last Cleaned Tracking
    @Published var lastCleanedDate: Date? = nil
    @Published var reminderInterval: ReminderInterval = .biweekly {
        didSet {
            defaults.set(reminderInterval.rawValue, forKey: reminderDaysKey)
            refreshReminderState()
        }
    }
    @Published var isCleaningOverdue: Bool = false
    @Published var lastCleanedSummary: String = "Henüz temizlik kaydı yok"

    // Camera & Port Mini Checklist
    @Published var checkedPhysicalItems: Set<String> = []
    @Published var highlightChecklistAfterClean: Bool = false

    // Callbacks
    var onLockStateChanged: ((Bool) -> Void)?
    var onPreLockCountdownChanged: ((Bool) -> Void)?
    var onReminderStatusChanged: (() -> Void)?

    // MARK: - Event Tap & Hardware Interception State
    fileprivate var eventTap: CFMachPort?
    private var runLoopSource: CFRunLoopSource?
    private var consumerHIDManager: IOHIDManager?
    private let mesaMonitor = TouchIDMesaMonitor()

    private var permissionPollTimer: Timer?
    private var reminderPollTimer: Timer?
    private var holdCheckTimer: Timer?
    private var countdownTimer: Timer?
    private var preLockDelayTimer: Timer?
    private var mesaPollCounter: Int = 0

    private var isCursorHidden: Bool = false
    private var isInPostUnlockGrace: Bool = false
    private var lockStartUptime: TimeInterval = 0

    // Per-finger previous normalized positions for gapless 1:1 stroke interpolation
    private var previousFingerPositions: [ObjectIdentifier: CGPoint] = [:]

    // Saved hardware F-key mode
    fileprivate static var savedHIDFKeyMode: Int? = nil
    fileprivate static var isHardwareTopRowRemapped: Bool = false

    // Hold-to-unlock tracking
    private var escDownTime: TimeInterval? = nil
    private var dualCmdDownTime: TimeInterval? = nil
    private var ctrlOptCmdDownTime: TimeInterval? = nil
    private var dualShiftDownTime: TimeInterval? = nil
    private var didCycleColorOnCurrentShiftHold: Bool = false
    private var lastOtherKeyDownTime: TimeInterval = 0

    private let escHoldRequiredSeconds: TimeInterval = 2.0
    private let modifierHoldRequiredSeconds: TimeInterval = 1.5
    private let shiftColorCycleHoldSeconds: TimeInterval = 0.35

    private init() {
        Self.recoverHardwareStateIfNeeded()
        loadPersistedState()
        startPermissionPolling()
        startReminderPolling()
        installCrashSafetyHandlers()

        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.checkAccessibilityNow()
        }
    }

    // MARK: - Persistence & Reminder Logic

    private func loadPersistedState() {
        if defaults.object(forKey: reminderDaysKey) != nil {
            let raw = defaults.integer(forKey: reminderDaysKey)
            reminderInterval = ReminderInterval(rawValue: raw) ?? .biweekly
        } else {
            reminderInterval = .biweekly
        }

        let ts = defaults.double(forKey: lastCleanedKey)
        if ts > 0 {
            lastCleanedDate = Date(timeIntervalSince1970: ts)
        }

        if let savedItems = defaults.stringArray(forKey: checkedItemsKey) {
            checkedPhysicalItems = Set(savedItems)
        }

        if defaults.object(forKey: transparentDelayKey) != nil {
            let rawDelay = defaults.integer(forKey: transparentDelayKey)
            transparentLockDelay = TransparentLockDelay(rawValue: rawDelay) ?? .tenSec
        } else {
            transparentLockDelay = .tenSec
        }

        refreshReminderState()
    }

    func recordCompletedCleaningSession() {
        let now = Date()
        lastCleanedDate = now
        defaults.set(now.timeIntervalSince1970, forKey: lastCleanedKey)
        highlightChecklistAfterClean = true
        refreshReminderState()
    }

    func togglePhysicalItem(_ item: PhysicalCheckItem) {
        if checkedPhysicalItems.contains(item.rawValue) {
            checkedPhysicalItems.remove(item.rawValue)
        } else {
            checkedPhysicalItems.insert(item.rawValue)
        }
        defaults.set(Array(checkedPhysicalItems), forKey: checkedItemsKey)
    }

    func markTouchIDCleaned() {
        if !cleanedKeyCodes.contains(Self.lockButtonKeyCode) {
            cleanedKeyCodes.insert(Self.lockButtonKeyCode)
            blockedEventCount += 1
        }
        if !checkedPhysicalItems.contains(PhysicalCheckItem.touchID.rawValue) {
            checkedPhysicalItems.insert(PhysicalCheckItem.touchID.rawValue)
            defaults.set(Array(checkedPhysicalItems), forKey: checkedItemsKey)
        }
    }

    func resetPhysicalChecklist() {
        checkedPhysicalItems.removeAll()
        highlightChecklistAfterClean = false
        defaults.removeObject(forKey: checkedItemsKey)
    }

    func cycleInspectionColor() {
        inspectionColor = inspectionColor.next
        NSSound(named: NSSound.Name("Tink"))?.play()
    }

    private func startReminderPolling() {
        reminderPollTimer?.invalidate()
        reminderPollTimer = Timer.scheduledTimer(withTimeInterval: 60.0, repeats: true) { [weak self] _ in
            self?.refreshReminderState()
        }
    }

    func refreshReminderState() {
        let now = Date()
        var overdue = false
        var summary = "Henüz temizlik kaydı yok"

        if let last = lastCleanedDate {
            let elapsedSeconds = max(0, now.timeIntervalSince(last))
            let days = Int(elapsedSeconds / 86400.0)
            let hours = Int(elapsedSeconds / 3600.0)
            let mins = Int(elapsedSeconds / 60.0)

            if mins < 2 {
                summary = "Son temizlik: Az önce"
            } else if hours < 1 {
                summary = "Son temizlik: \(mins) dk önce"
            } else if days == 0 {
                summary = "Son temizlik: Bugün"
            } else if days == 1 {
                summary = "Son temizlik: Dün"
            } else {
                summary = "Son temizlik: \(days) gün önce"
            }

            if reminderInterval != .off && days >= reminderInterval.rawValue {
                overdue = true
                summary = "\(days) gündür silinmedi • Temizlik zamanı!"
            }
        }

        let changed = (isCleaningOverdue != overdue) || (lastCleanedSummary != summary)
        isCleaningOverdue = overdue
        lastCleanedSummary = summary

        if changed {
            onReminderStatusChanged?()
        }
    }

    // MARK: - Accessibility Permissions

    func checkAccessibilityNow() {
        let trusted = AXIsProcessTrusted()
        if isAccessibilityGranted != trusted {
            isAccessibilityGranted = trusted
        }
        if trusted {
            errorMessage = nil
        }
    }

    func resetAndRequestAccessibilityPermission() {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/tccutil")
        proc.arguments = ["reset", "Accessibility", "com.ayberksekin.TemizMac"]
        try? proc.run()
        proc.waitUntilExit()

        checkAccessibilityNow()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.requestAccessibilityPermission()
        }
    }

    func startPermissionPolling() {
        permissionPollTimer?.invalidate()
        let timer = Timer(timeInterval: 0.8, repeats: true) { [weak self] _ in
            DispatchQueue.main.async {
                self?.checkAccessibilityNow()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        permissionPollTimer = timer
    }

    func requestAccessibilityPermission() {
        let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [promptKey: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        isAccessibilityGranted = trusted

        if !trusted {
            if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
                NSWorkspace.shared.open(url)
            }
        }
    }

    // MARK: - Start & Stop Cleaning Mode

    func startCleaningMode(overrideMode: ScreenMode? = nil) {
        if isCountingDownToLock {
            cancelPreLockCountdown()
            return
        }
        guard !isLocked && !isPreparingLock else { return }

        if let overrideMode = overrideMode {
            screenMode = overrideMode
        }

        isAccessibilityGranted = AXIsProcessTrusted()
        guard isAccessibilityGranted else {
            errorMessage = "Kilidi başlatmak için önce Erişilebilirlik izni vermeniz gerekiyor."
            requestAccessibilityPermission()
            return
        }

        errorMessage = nil

        // Transparent Lock delayed start so user has time to open & fullscreen their app/video
        if screenMode == .transparentLock && transparentLockDelay.rawValue > 0 {
            beginPreLockCountdown(seconds: transparentLockDelay.rawValue)
            return
        }

        isPreparingLock = true

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.engageLock()
        }
    }

    private func beginPreLockCountdown(seconds: Int) {
        preLockDelayTimer?.invalidate()
        preLockCountdownSeconds = seconds
        isCountingDownToLock = true
        onPreLockCountdownChanged?(true)

        let timer = Timer(timeInterval: 1.0, repeats: true) { [weak self] t in
            guard let self = self, self.isCountingDownToLock else {
                t.invalidate()
                return
            }
            if self.preLockCountdownSeconds <= 1 {
                t.invalidate()
                self.preLockDelayTimer = nil
                self.preLockCountdownSeconds = 0
                self.isCountingDownToLock = false
                self.onPreLockCountdownChanged?(false)
                NSSound(named: NSSound.Name("Tink"))?.play()
                self.engageLock()
            } else {
                self.preLockCountdownSeconds -= 1
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        preLockDelayTimer = timer
    }

    func cancelPreLockCountdown() {
        preLockDelayTimer?.invalidate()
        preLockDelayTimer = nil
        preLockCountdownSeconds = 0
        if isCountingDownToLock {
            isCountingDownToLock = false
            onPreLockCountdownChanged?(false)
        }
    }

    private func engageLock() {
        isPreparingLock = false
        guard !isLocked else { return }

        blockedEventCount = 0
        cleanedKeyCodes.removeAll()
        trackpadZonesCleaned.removeAll()
        activeTrackpadTouches.removeAll()
        previousFingerPositions.removeAll()
        mouseButtonsCleaned = false
        unlockHoldProgress = 0.0
        unlockHoldLabel = ""
        justUnlocked = false
        isInPostUnlockGrace = false
        mesaPollCounter = 0
        lockStartUptime = ProcessInfo.processInfo.systemUptime
        resetHoldTimers()

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        let allEventsMask = CGEventMask(bitPattern: ~0)

        var tap = CGEvent.tapCreate(
            tap: .cghidEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: allEventsMask,
            callback: inputBlockerEventTapCallback,
            userInfo: selfPtr
        )

        if tap == nil {
            var fallbackMask: CGEventMask = 0
            let rawTypes: [UInt32] = [
                1, 2, 3, 4, 5, 6, 7,
                10, 11, 12,
                14,
                18, 19, 20,
                22, 23, 24,
                25, 26, 27,
                29, 30, 31, 32, 33, 34, 37
            ]
            for t in rawTypes {
                fallbackMask |= (1 << CGEventMask(t))
            }
            tap = CGEvent.tapCreate(
                tap: .cghidEventTap,
                place: .headInsertEventTap,
                options: .defaultTap,
                eventsOfInterest: fallbackMask,
                callback: inputBlockerEventTapCallback,
                userInfo: selfPtr
            )
        }

        guard let createdTap = tap else {
            isAccessibilityGranted = AXIsProcessTrusted()
            errorMessage = "Giriş kilidi oluşturulamadı. Lütfen Sistem Ayarları > Gizlilik ve Güvenlik > Erişilebilirlik altından TemizMac iznini kapatıp tekrar açın."
            return
        }

        eventTap = createdTap
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, createdTap, 0)
        runLoopSource = source
        CFRunLoopAddSource(CFRunLoopGetMain(), source, .commonModes)
        CGEvent.tapEnable(tap: createdTap, enable: true)

        // Enable F1..F12 + Touch ID / Lock button hardware detection & interception
        Self.enableTopRowHardwareInterception()
        mesaMonitor.resetBaseline()
        startConsumerLockButtonMonitor()

        if let screen = NSScreen.main {
            let center = CGPoint(x: screen.frame.midX, y: screen.frame.midY)
            CGWarpMouseCursorPosition(center)
        }
        CGAssociateMouseAndMouseCursorPosition(0)
        hideCursorIfNeeded()

        if screenMode == .transparentLock {
            // Do NOT pass .disableProcessSwitching without .hideDock and .hideMenuBar:
            // AppKit throws NSInvalidArgumentException (SIGABRT) if .disableProcessSwitching is set without hiding both Dock and Menu Bar.
            // CGEventTap at kCGHIDEventTap already intercepts Cmd+Tab, gestures, clicks, and all keys while keeping Dock & Menu Bar visible.
            NSApp.presentationOptions = []
        } else {
            NSApp.presentationOptions = [
                .hideDock,
                .hideMenuBar,
                .disableProcessSwitching,
                .disableHideApplication
            ]
        }

        isLocked = true
        onLockStateChanged?(true)

        startHoldProgressTimer()
        startAutoUnlockCountdown()
    }

    func triggerUnlock() {
        guard isLocked && !isInPostUnlockGrace else { return }
        isInPostUnlockGrace = true
        justUnlocked = true
        unlockHoldProgress = 1.0
        unlockHoldLabel = "Kilit Açıldı!"

        NSSound(named: NSSound.Name("Glass"))?.play()

        let sessionDuration = ProcessInfo.processInfo.systemUptime - lockStartUptime
        if screenMode != .transparentLock && (sessionDuration >= 3.0 || blockedEventCount > 0) {
            recordCompletedCleaningSession()
        }

        holdCheckTimer?.invalidate()
        holdCheckTimer = nil
        countdownTimer?.invalidate()
        countdownTimer = nil

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in
            self?.stopCleaningModeImmediate()
        }
    }

    func stopCleaningModeImmediate() {
        cancelPreLockCountdown()
        holdCheckTimer?.invalidate()
        holdCheckTimer = nil
        countdownTimer?.invalidate()
        countdownTimer = nil
        resetHoldTimers()
        stopConsumerLockButtonMonitor()

        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
            if let source = runLoopSource {
                CFRunLoopRemoveSource(CFRunLoopGetMain(), source, .commonModes)
            }
            CFMachPortInvalidate(tap)
        }
        eventTap = nil
        runLoopSource = nil

        Self.restoreTopRowHardwareInterception()
        CGAssociateMouseAndMouseCursorPosition(1)
        unhideCursorIfNeeded()
        NSApp.presentationOptions = []

        isInPostUnlockGrace = false
        justUnlocked = false
        unlockHoldProgress = 0.0
        unlockHoldLabel = ""
        remainingSeconds = nil
        activeTrackpadTouches.removeAll()
        previousFingerPositions.removeAll()

        if isLocked {
            isLocked = false
            onLockStateChanged?(false)
        }
    }

    // MARK: - Consumer HID Monitor for Mechanical Lock / Eject Key Press

    private func startConsumerLockButtonMonitor() {
        stopConsumerLockButtonMonitor()

        let mgr = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
        let match: [String: Any] = [
            kIOHIDPrimaryUsagePageKey as String: 12,
            kIOHIDPrimaryUsageKey as String: 1
        ]
        IOHIDManagerSetDeviceMatching(mgr, match as CFDictionary)

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()
        IOHIDManagerRegisterInputValueCallback(mgr, { context, _, _, value in
            guard let context = context else { return }
            let elem = IOHIDValueGetElement(value)
            let usagePage = IOHIDElementGetUsagePage(elem)
            let usage = IOHIDElementGetUsage(elem)
            let intVal = IOHIDValueGetIntegerValue(value)

            // Consumer Page 0x0C: 0x30 (Power/Lock), 0xB8 (Eject), 0x19E (Terminal Lock)
            if usagePage == 0x0C && (usage == 0x30 || usage == 0xB8 || usage == 0x19E) && intVal > 0 {
                let blocker = Unmanaged<InputBlocker>.fromOpaque(context).takeUnretainedValue()
                DispatchQueue.main.async {
                    if blocker.isLocked {
                        blocker.markTouchIDCleaned()
                    }
                }
            }
        }, selfPtr)

        IOHIDManagerScheduleWithRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        IOHIDManagerOpen(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
        consumerHIDManager = mgr
    }

    private func stopConsumerLockButtonMonitor() {
        if let mgr = consumerHIDManager {
            IOHIDManagerUnscheduleFromRunLoop(mgr, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
            IOHIDManagerClose(mgr, IOOptionBits(kIOHIDOptionsTypeNone))
        }
        consumerHIDManager = nil
    }

    // MARK: - True 1:1 Hardware Trackpad NSTouch Handler

    func handleHardwareTrackpadTouches(_ event: NSEvent) {
        guard isLocked && !isInPostUnlockGrace else { return }

        let activeTouches = event.touches(matching: [.began, .moved, .stationary], in: nil)

        var currentPoints: [CGPoint] = []
        var updatedPrev: [ObjectIdentifier: CGPoint] = [:]

        for touch in activeTouches {
            // touch.normalizedPosition is in [0..1, 0..1] where (0,0) is physical bottom-left of trackpad
            let nx = min(1.0, max(0.0, touch.normalizedPosition.x))
            let ny = min(1.0, max(0.0, 1.0 - touch.normalizedPosition.y)) // 0 = top edge, 1 = bottom edge
            let pt = CGPoint(x: nx, y: ny)
            currentPoints.append(pt)

            let idKey = ObjectIdentifier(touch.identity as AnyObject)
            if let prev = previousFingerPositions[idKey] {
                // Interpolate along this exact finger's physical path so fast wipes don't leave gaps
                let dist = hypot(pt.x - prev.x, pt.y - prev.y)
                let steps = max(1, min(12, Int(dist * 24.0)))
                for i in 0...steps {
                    let t = CGFloat(i) / CGFloat(steps)
                    let sx = prev.x + (pt.x - prev.x) * t
                    let sy = prev.y + (pt.y - prev.y) * t
                    markExactTrackpadCell(normX: sx, normY: sy)
                }
            } else {
                markExactTrackpadCell(normX: nx, normY: ny)
            }
            updatedPrev[idKey] = pt
        }

        previousFingerPositions = updatedPrev
        activeTrackpadTouches = currentPoints
    }

    private func markExactTrackpadCell(normX: CGFloat, normY: CGFloat) {
        let col = max(0, min(Self.trackpadCols - 1, Int(normX * CGFloat(Self.trackpadCols))))
        let row = max(0, min(Self.trackpadRows - 1, Int(normY * CGFloat(Self.trackpadRows))))
        let zone = row * Self.trackpadCols + col
        if !trackpadZonesCleaned.contains(zone) {
            trackpadZonesCleaned.insert(zone)
        }
    }

    // MARK: - Timers

    private func startHoldProgressTimer() {
        holdCheckTimer?.invalidate()
        holdCheckTimer = Timer.scheduledTimer(withTimeInterval: 0.03, repeats: true) { [weak self] _ in
            self?.evaluateHoldProgress()
        }
        if let timer = holdCheckTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func startAutoUnlockCountdown() {
        countdownTimer?.invalidate()
        // Transparent Lock is always unlimited (stays locked until user explicitly exits)
        if screenMode == .transparentLock {
            remainingSeconds = nil
            return
        }
        let seconds = autoUnlockDuration.rawValue
        guard seconds > 0 else {
            remainingSeconds = nil
            return
        }
        remainingSeconds = seconds
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self, self.isLocked, !self.isInPostUnlockGrace else { return }
            if let rem = self.remainingSeconds {
                if rem <= 1 {
                    self.remainingSeconds = 0
                    self.triggerUnlock()
                } else {
                    self.remainingSeconds = rem - 1
                }
            }
        }
        if let timer = countdownTimer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    private func resetHoldTimers() {
        escDownTime = nil
        dualCmdDownTime = nil
        ctrlOptCmdDownTime = nil
        dualShiftDownTime = nil
        didCycleColorOnCurrentShiftHold = false
    }

    private func evaluateHoldProgress() {
        guard isLocked && !isInPostUnlockGrace else { return }
        let now = ProcessInfo.processInfo.systemUptime

        // Poll Touch ID capacitive sensor every ~0.15s (every 5 ticks of 0.03s timer)
        mesaPollCounter += 1
        if mesaPollCounter >= 5 {
            mesaPollCounter = 0
            if mesaMonitor.hasDetectedTouchSinceBaseline() {
                markTouchIDCleaned()
            }
        }

        if screenMode == .inspectionLight,
           let shiftStart = dualShiftDownTime,
           !didCycleColorOnCurrentShiftHold,
           (now - shiftStart) >= shiftColorCycleHoldSeconds {
            didCycleColorOnCurrentShiftHold = true
            cycleInspectionColor()
        }

        var bestProgress: Double = 0.0
        var label: String = ""

        if let escStart = escDownTime {
            let p = min(1.0, (now - escStart) / escHoldRequiredSeconds)
            if p > bestProgress {
                bestProgress = p
                label = "Çıkmak için ESC basılı tutuluyor..."
            }
        }

        if let cmdStart = dualCmdDownTime {
            let p = min(1.0, (now - cmdStart) / modifierHoldRequiredSeconds)
            if p > bestProgress {
                bestProgress = p
                label = "Çıkmak için Sol ⌘ + Sağ ⌘ basılı tutuluyor..."
            }
        }

        if let comboStart = ctrlOptCmdDownTime {
            let p = min(1.0, (now - comboStart) / modifierHoldRequiredSeconds)
            if p > bestProgress {
                bestProgress = p
                label = "Çıkmak için ⌃ + ⌥ + ⌘ basılı tutuluyor..."
            }
        }

        if abs(unlockHoldProgress - bestProgress) > 0.005 {
            unlockHoldProgress = bestProgress
        }
        if unlockHoldLabel != label {
            unlockHoldLabel = label
        }

        if bestProgress >= 1.0 {
            triggerUnlock()
        }
    }

    // MARK: - Event Handling from C Callback

    fileprivate func reenableTap() {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }

    fileprivate func handleInterceptedEvent(type: CGEventType, event: CGEvent) {
        if isInPostUnlockGrace {
            return
        }

        let now = ProcessInfo.processInfo.systemUptime
        let rawType = type.rawValue

        switch type {
        case .keyDown:
            let rawCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
            let keyCode = Self.normalizeKeyCode(rawCode)
            let isAutorepeat = event.getIntegerValueField(.keyboardEventAutorepeat) != 0

            if !isAutorepeat {
                blockedEventCount += 1
            }
            cleanedKeyCodes.insert(keyCode)

            if keyCode == 53 { // ESC
                if escDownTime == nil && (now - lastOtherKeyDownTime) > 0.20 {
                    escDownTime = now
                }
            } else {
                lastOtherKeyDownTime = now
                resetHoldTimers()
            }

        case .keyUp:
            let rawCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
            let keyCode = Self.normalizeKeyCode(rawCode)
            cleanedKeyCodes.insert(keyCode)
            if keyCode == 53 {
                escDownTime = nil
            }

        case .flagsChanged:
            let rawCode = Int(event.getIntegerValueField(.keyboardEventKeycode))
            let keyCode = Self.normalizeKeyCode(rawCode)

            // Only record actual physical modifier keys — ignores synthetic flagsChanged with keyCode 0 ('A')!
            if Self.validModifierKeyCodes.contains(keyCode) {
                blockedEventCount += 1
                cleanedKeyCodes.insert(keyCode)
                escDownTime = nil
            }

            let flags = event.flags
            let rawFlags = flags.rawValue

            let bothCommandsHeld = flags.contains(.maskCommand)
                && ((rawFlags & 0x18) == 0x18)
                && !flags.contains(.maskShift)
                && !flags.contains(.maskControl)
                && !flags.contains(.maskAlternate)

            if bothCommandsHeld && (now - lastOtherKeyDownTime) > 0.20 {
                if dualCmdDownTime == nil {
                    dualCmdDownTime = now
                }
            } else {
                dualCmdDownTime = nil
            }

            let bothShiftsHeld = flags.contains(.maskShift)
                && ((rawFlags & 0x06) == 0x06)
                && !flags.contains(.maskCommand)
                && !flags.contains(.maskControl)
                && !flags.contains(.maskAlternate)

            if bothShiftsHeld && (now - lastOtherKeyDownTime) > 0.20 {
                if dualShiftDownTime == nil {
                    dualShiftDownTime = now
                    didCycleColorOnCurrentShiftHold = false
                }
            } else {
                dualShiftDownTime = nil
                didCycleColorOnCurrentShiftHold = false
            }

            let ctrlOptCmdHeld = flags.contains(.maskControl)
                && flags.contains(.maskAlternate)
                && flags.contains(.maskCommand)
                && !flags.contains(.maskShift)

            if ctrlOptCmdHeld && (now - lastOtherKeyDownTime) > 0.20 {
                if ctrlOptCmdDownTime == nil {
                    ctrlOptCmdDownTime = now
                }
            } else {
                ctrlOptCmdDownTime = nil
            }

        case .leftMouseDown, .rightMouseDown, .otherMouseDown:
            blockedEventCount += 1
            mouseButtonsCleaned = true

        case .scrollWheel:
            blockedEventCount += 1

        default:
            if rawType == 14 {
                handleSystemDefinedMediaEvent(event)
            }
        }
    }

    private func handleSystemDefinedMediaEvent(_ cgEvent: CGEvent) {
        guard let nsEvent = NSEvent(cgEvent: cgEvent) else {
            blockedEventCount += 1
            return
        }

        if nsEvent.subtype.rawValue == 8 {
            let keyType = Int((nsEvent.data1 & 0xFFFF0000) >> 16)
            let keyFlags = (nsEvent.data1 & 0x0000FFFF)
            let isKeyDown = (((keyFlags & 0xFF00) >> 8) == 0x0A)
            if isKeyDown {
                blockedEventCount += 1
            }

            if let mappedCode = Self.mapNXKeyTypeToVirtualKeyCode(keyType) {
                if mappedCode == Self.lockButtonKeyCode {
                    markTouchIDCleaned()
                } else {
                    cleanedKeyCodes.insert(mappedCode)
                }
                lastOtherKeyDownTime = ProcessInfo.processInfo.systemUptime
                resetHoldTimers()
            }
        } else if nsEvent.subtype.rawValue == 1 || nsEvent.subtype.rawValue == 6 {
            markTouchIDCleaned()
        }
    }

    private static func normalizeKeyCode(_ code: Int) -> Int {
        switch code {
        case 179: return 63  // Apple Silicon Globe / fn key -> fn (63), NOT F5!
        case 145: return 122 // Special Brightness Down -> F1
        case 144: return 120 // Special Brightness Up -> F2
        case 160: return 99  // Special Mission Control -> F3
        case 177: return 118 // Special Spotlight -> F4
        case 176: return 96  // Special Dictation -> F5
        case 178: return 97  // Special Focus / DND -> F6
        default: return code
        }
    }

    private static func mapNXKeyTypeToVirtualKeyCode(_ nxKeyType: Int) -> Int? {
        switch nxKeyType {
        case 3: return 122
        case 2: return 120
        case 22: return 96
        case 21, 23: return 97
        case 18, 20: return 98
        case 16: return 100
        case 17, 19: return 101
        case 7: return 109
        case 1: return 103
        case 0: return 111
        case 6, 14: return lockButtonKeyCode
        default: return nil
        }
    }

    // MARK: - Hardware F1-F12 & Lock/Touch ID Interception

    fileprivate static func enableTopRowHardwareInterception() {
        guard !isHardwareTopRowRemapped else { return }
        isHardwareTopRowRemapped = true

        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        if service != 0 {
            var connect: io_connect_t = 0
            if IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connect) == KERN_SUCCESS {
                let key = "HIDFKeyMode" as CFString
                var oldVal: Unmanaged<CFTypeRef>?
                if IOHIDCopyCFTypeParameter(connect, key, &oldVal) == KERN_SUCCESS,
                   let num = oldVal?.takeRetainedValue() as? NSNumber {
                    savedHIDFKeyMode = num.intValue
                } else {
                    savedHIDFKeyMode = 0
                }
                if UserDefaults.standard.object(forKey: crashRecoveryFKeyModeKey) == nil {
                    UserDefaults.standard.set(savedHIDFKeyMode ?? 0, forKey: crashRecoveryFKeyModeKey)
                }
                IOHIDSetCFTypeParameter(connect, key, NSNumber(value: 1))
                IOServiceClose(connect)
            }
            IOObjectRelease(service)
        }

        // Remap Consumer Power/Lock (0x0C/0x30 = 51539607600) -> Consumer Eject (0x0C/0xB8 = 51539607736)
        // Same Consumer UsagePage (0x0C), so AppleM68Buttons dispatches Eject instead of locking the screen!
        let mappingJSON = "{\"UserKeyMapping\":[{\"HIDKeyboardModifierMappingSrc\":51539607600,\"HIDKeyboardModifierMappingDst\":51539607736}]}"
        runHidutilMapping(mappingJSON)
    }

    fileprivate static func restoreTopRowHardwareInterception() {
        guard isHardwareTopRowRemapped else { return }
        isHardwareTopRowRemapped = false

        let restoreMode = savedHIDFKeyMode
            ?? (UserDefaults.standard.object(forKey: crashRecoveryFKeyModeKey) as? Int)
            ?? 0
        savedHIDFKeyMode = nil
        UserDefaults.standard.removeObject(forKey: crashRecoveryFKeyModeKey)

        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        if service != 0 {
            var connect: io_connect_t = 0
            if IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connect) == KERN_SUCCESS {
                let key = "HIDFKeyMode" as CFString
                IOHIDSetCFTypeParameter(connect, key, NSNumber(value: restoreMode))
                IOServiceClose(connect)
            }
            IOObjectRelease(service)
        }

        runHidutilMapping("{\"UserKeyMapping\":[]}")
    }

    private static func runHidutilMapping(_ json: String) {
        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: "/usr/bin/hidutil")
        proc.arguments = ["property", "--set", json]
        proc.standardOutput = Pipe()
        proc.standardError = Pipe()
        try? proc.run()
        proc.waitUntilExit()
    }

    // MARK: - Cursor & Process Safety

    private func hideCursorIfNeeded() {
        if !isCursorHidden {
            NSCursor.hide()
            isCursorHidden = true
        }
    }

    private func unhideCursorIfNeeded() {
        if isCursorHidden {
            NSCursor.unhide()
            isCursorHidden = false
        }
    }

    private static func recoverHardwareStateIfNeeded() {
        let saved = (UserDefaults.standard.object(forKey: crashRecoveryFKeyModeKey) as? Int) ?? 0
        UserDefaults.standard.removeObject(forKey: crashRecoveryFKeyModeKey)

        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching(kIOHIDSystemClass))
        if service != 0 {
            var connect: io_connect_t = 0
            if IOServiceOpen(service, mach_task_self_, UInt32(kIOHIDParamConnectType), &connect) == KERN_SUCCESS {
                let key = "HIDFKeyMode" as CFString
                IOHIDSetCFTypeParameter(connect, key, NSNumber(value: saved))
                IOServiceClose(connect)
            }
            IOObjectRelease(service)
        }
        runHidutilMapping("{\"UserKeyMapping\":[]}")
    }

    private func installCrashSafetyHandlers() {
        signal(SIGINT) { _ in
            InputBlocker.restoreTopRowHardwareInterception()
            CGAssociateMouseAndMouseCursorPosition(1)
            exit(0)
        }
        signal(SIGTERM) { _ in
            InputBlocker.restoreTopRowHardwareInterception()
            CGAssociateMouseAndMouseCursorPosition(1)
            exit(0)
        }
        signal(SIGABRT) { _ in
            InputBlocker.restoreTopRowHardwareInterception()
            CGAssociateMouseAndMouseCursorPosition(1)
        }
    }

    var cleaningProgressPercentage: Int {
        let matchedKeys = cleanedKeyCodes.intersection(Self.mapKeyCodes).count
        let keyRatio = min(1.0, Double(matchedKeys) / Double(Self.mapKeyCodes.count))
        let padRatio = min(1.0, Double(trackpadZonesCleaned.count) / Double(Self.trackpadTotalZones))
        return min(100, Int(round((keyRatio * 0.75 + padRatio * 0.25) * 100.0)))
    }
}

// MARK: - C Event Tap Callback

private func inputBlockerEventTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo = userInfo else {
        return Unmanaged.passUnretained(event)
    }

    let blocker = Unmanaged<InputBlocker>.fromOpaque(userInfo).takeUnretainedValue()

    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        blocker.reenableTap()
        return nil
    }

    guard blocker.isLocked else {
        return Unmanaged.passUnretained(event)
    }

    // Allow raw NSEventTypeGesture (29) to reach our frontmost OverlayWindow's TrackpadTouchCaptureView
    // so AppKit delivers true 1:1 hardware NSTouch.normalizedPosition coordinates!
    // All action events (clicks, scrollWheel=22, magnify=30, swipe=31, rotate=18, pressure=34, keys) are still swallowed below.
    if type.rawValue == 29 && blocker.screenMode == .keyboardMap {
        return Unmanaged.passUnretained(event)
    }

    blocker.handleInterceptedEvent(type: type, event: event)
    return nil
}
