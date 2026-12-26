import SwiftUI

struct KeySpec: Identifiable {
    let id: String
    let codes: [Int]
    let label: String
    let width: CGFloat
    let stackedBottomLabel: String?
    let stackedBottomCodes: [Int]

    init(
        _ label: String,
        codes: [Int],
        width: CGFloat = 1.0,
        idSuffix: String = "",
        stackedBottomLabel: String? = nil,
        stackedBottomCodes: [Int] = []
    ) {
        self.id = "\(label)-\(codes.map(String.init).joined(separator: "_"))-\(idSuffix)"
        self.codes = codes
        self.label = label
        self.width = width
        self.stackedBottomLabel = stackedBottomLabel
        self.stackedBottomCodes = stackedBottomCodes
    }
}

struct CleaningOverlayView: View {
    @ObservedObject var blocker: InputBlocker
    let isPrimaryScreen: Bool

    private static let keyboardRows: [[KeySpec]] = [
        [
            KeySpec("esc", codes: [53], width: 1.45),
            KeySpec("F1", codes: [122]),
            KeySpec("F2", codes: [120]),
            KeySpec("F3", codes: [99]),
            KeySpec("F4", codes: [118]),
            KeySpec("F5", codes: [96]),
            KeySpec("F6", codes: [97]),
            KeySpec("F7", codes: [98]),
            KeySpec("F8", codes: [100]),
            KeySpec("F9", codes: [101]),
            KeySpec("F10", codes: [109]),
            KeySpec("F11", codes: [103]),
            KeySpec("F12", codes: [111]),
            KeySpec("🔒", codes: [InputBlocker.lockButtonKeyCode], width: 1.0, idSuffix: "touchid")
        ],
        [
            KeySpec("\"", codes: [10]),
            KeySpec("1", codes: [18]),
            KeySpec("2", codes: [19]),
            KeySpec("3", codes: [20]),
            KeySpec("4", codes: [21]),
            KeySpec("5", codes: [23]),
            KeySpec("6", codes: [22]),
            KeySpec("7", codes: [26]),
            KeySpec("8", codes: [28]),
            KeySpec("9", codes: [25]),
            KeySpec("0", codes: [29]),
            KeySpec("*", codes: [27]),
            KeySpec("-", codes: [24]),
            KeySpec("⌫", codes: [51], width: 1.55)
        ],
        [
            KeySpec("⇥", codes: [48], width: 1.55),
            KeySpec("Q", codes: [12]),
            KeySpec("W", codes: [13]),
            KeySpec("E", codes: [14]),
            KeySpec("R", codes: [15]),
            KeySpec("T", codes: [17]),
            KeySpec("Y", codes: [16]),
            KeySpec("U", codes: [32]),
            KeySpec("I", codes: [34]),
            KeySpec("O", codes: [31]),
            KeySpec("P", codes: [35]),
            KeySpec("Ğ", codes: [33]),
            KeySpec("Ü", codes: [30]),
            KeySpec(",", codes: [42], width: 1.0)
        ],
        [
            KeySpec("⇪", codes: [57], width: 1.8),
            KeySpec("A", codes: [0]),
            KeySpec("S", codes: [1]),
            KeySpec("D", codes: [2]),
            KeySpec("F", codes: [3]),
            KeySpec("G", codes: [5]),
            KeySpec("H", codes: [4]),
            KeySpec("J", codes: [38]),
            KeySpec("K", codes: [40]),
            KeySpec("L", codes: [37]),
            KeySpec("Ş", codes: [41]),
            KeySpec("İ", codes: [39]),
            KeySpec("⏎", codes: [36], width: 1.75)
        ],
        [
            KeySpec("⇧", codes: [56], width: 1.35, idSuffix: "L"),
            KeySpec("<", codes: [50], width: 1.0, idSuffix: "iso"),
            KeySpec("Z", codes: [6]),
            KeySpec("X", codes: [7]),
            KeySpec("C", codes: [8]),
            KeySpec("V", codes: [9]),
            KeySpec("B", codes: [11]),
            KeySpec("N", codes: [45]),
            KeySpec("M", codes: [46]),
            KeySpec("Ö", codes: [43]),
            KeySpec("Ç", codes: [47]),
            KeySpec(".", codes: [44]),
            KeySpec("⇧", codes: [60], width: 2.2, idSuffix: "R")
        ],
        [
            KeySpec("fn", codes: [63], width: 1.0),
            KeySpec("⌃", codes: [59], width: 1.0, idSuffix: "L"),
            KeySpec("⌥", codes: [58], width: 1.15, idSuffix: "L"),
            KeySpec("⌘", codes: [55], width: 1.35, idSuffix: "L"),
            KeySpec("Boşluk", codes: [49], width: 4.85),
            KeySpec("⌘", codes: [54], width: 1.35, idSuffix: "R"),
            KeySpec("⌥", codes: [61], width: 1.15, idSuffix: "R"),
            KeySpec("◀", codes: [123], width: 0.9, idSuffix: "arrowL"),
            KeySpec("▲", codes: [126], width: 0.9, idSuffix: "arrowUD", stackedBottomLabel: "▼", stackedBottomCodes: [125]),
            KeySpec("▶", codes: [124], width: 0.9, idSuffix: "arrowR")
        ]
    ]

    var body: some View {
        ZStack {
            overlayBackground
                .ignoresSafeArea()

            if isPrimaryScreen {
                primaryOverlayLayout

                if blocker.unlockHoldProgress > 0.02 || blocker.justUnlocked {
                    unlockProgressModal
                }
            }
        }
    }

    @ViewBuilder
    private var overlayBackground: some View {
        switch blocker.screenMode {
        case .keyboardMap:
            Color.black
        case .inspectionLight:
            switch blocker.inspectionColor {
            case .black:
                Color.black
            case .white:
                Color.white
            case .gray:
                Color(white: 0.5)
            }
        case .transparentLock:
            Color.clear
        }
    }

    @ViewBuilder
    private var primaryOverlayLayout: some View {
        switch blocker.screenMode {
        case .transparentLock:
            VStack {
                transparentLockTopBadge
                    .padding(.top, 36)
                Spacer()
            }
            .padding(.horizontal, 24)

        case .keyboardMap:
            VStack(spacing: 20) {
                Spacer()
                keyboardCleaningMapContent
                Spacer()
                bottomExitPill
                    .padding(.bottom, 30)
            }
            .padding(.horizontal, 32)

        case .inspectionLight:
            VStack {
                Spacer()
                inspectionBottomBar
                    .padding(.bottom, 30)
            }
            .padding(.horizontal, 32)
        }
    }

    // MARK: - Transparent Lock Floating Badge (Cat / Child / Movie Mode)

    private var transparentLockTopBadge: some View {
        HStack(spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundColor(.mint)
                Text("Şeffaf Kilit Aktif")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
            }

            if let rem = blocker.remainingSeconds {
                Text("•").foregroundColor(.white.opacity(0.35))
                Text(formatTime(rem))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .foregroundColor(.cyan)
            }

            if blocker.blockedEventCount > 0 {
                Text("•").foregroundColor(.white.opacity(0.35))
                Text("\(blocker.blockedEventCount) dokunuş engellendi")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
            }

            Text("•").foregroundColor(.white.opacity(0.35))

            HStack(spacing: 5) {
                Text("Çıkış:")
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.7))
                miniOverlayKeycap("esc", lightBg: false)
                Text("2 sn")
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.7))
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(Color(red: 0.05, green: 0.07, blue: 0.11).opacity(0.84))
                .overlay(
                    Capsule()
                        .stroke(Color.cyan.opacity(0.38), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.35), radius: 12, y: 4)
        )
    }

    // MARK: - Inspection Light Adaptive Bottom Bar (Black / White / Gray)

    private var inspectionBottomBar: some View {
        let lightBg = blocker.inspectionColor.isLightBackground
        let fgColor: Color = lightBg ? Color.black.opacity(0.82) : Color.white.opacity(0.46)
        let fillBg: Color = lightBg ? Color.black.opacity(0.08) : Color.white.opacity(0.04)
        let borderBg: Color = lightBg ? Color.black.opacity(0.16) : Color.white.opacity(0.08)

        return HStack(spacing: 13) {
            HStack(spacing: 6) {
                Circle()
                    .fill(lightBg ? Color.blue : Color.mint)
                    .frame(width: 7, height: 7)
                Text("\(blocker.inspectionColor.rawValue) — \(blocker.inspectionColor.purpose)")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
            }

            Text("•").opacity(0.4)

            HStack(spacing: 5) {
                Text("Renk değiştir:")
                    .font(.system(size: 12))
                miniOverlayKeycap("Sol ⇧", lightBg: lightBg)
                Text("+")
                    .font(.system(size: 11))
                miniOverlayKeycap("Sağ ⇧", lightBg: lightBg)
            }

            Text("•").opacity(0.4)

            HStack(spacing: 5) {
                Text("Çıkış:")
                    .font(.system(size: 12))
                miniOverlayKeycap("esc", lightBg: lightBg)
                Text("2 sn")
                    .font(.system(size: 12))
            }

            if let rem = blocker.remainingSeconds {
                Text("•").opacity(0.4)
                Text(formatTime(rem))
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
            }
        }
        .foregroundColor(fgColor)
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(fillBg)
                .overlay(Capsule().stroke(borderBg, lineWidth: 1))
        )
    }

    // MARK: - Realistic MacBook Top-Case Cleaning Map

    private var keyboardCleaningMapContent: some View {
        VStack(spacing: 16) {
            topHudBar

            physicalHardwareReminderBar

            VStack(spacing: 18) {
                keyboardGridView
                trackpadAndMouseDeck
            }
            .padding(.horizontal, 26)
            .padding(.top, 20)
            .padding(.bottom, 18)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(Color.white.opacity(0.022))
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.04)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                ),
                                lineWidth: 1
                            )
                    )
            )
        }
    }

    private var physicalHardwareReminderBar: some View {
        HStack(spacing: 12) {
            Text("Unutulmaması Gerekenler:")
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.42))

            ForEach(PhysicalCheckItem.allCases) { item in
                let done = blocker.checkedPhysicalItems.contains(item.rawValue)
                HStack(spacing: 5) {
                    Image(systemName: done ? "checkmark.circle.fill" : item.iconName)
                        .font(.system(size: 11))
                        .foregroundColor(done ? .mint : .cyan.opacity(0.75))
                    Text(item.rawValue)
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundColor(done ? .mint.opacity(0.9) : .white.opacity(0.55))
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(done ? Color.mint.opacity(0.12) : Color.white.opacity(0.035))
                        .overlay(
                            Capsule()
                                .stroke(done ? Color.mint.opacity(0.4) : Color.white.opacity(0.07), lineWidth: 0.8)
                        )
                )
            }
        }
    }

    private var topHudBar: some View {
        let pct = blocker.cleaningProgressPercentage

        return HStack(spacing: 18) {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(.mint)
                Text("Girişler Kilitli")
                    .font(.system(size: 13.5, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.82))
            }

            hudDivider

            HStack(spacing: 10) {
                Text("Temizlenen")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.5))

                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                        .frame(width: 90, height: 6)

                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.cyan, .mint],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(6, CGFloat(pct) * 0.9), height: 6)
                        .animation(.easeOut(duration: 0.2), value: pct)
                }

                Text("%\(pct)")
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundColor(.mint)
            }

            hudDivider

            HStack(spacing: 6) {
                Text("Engellenen:")
                    .font(.system(size: 12.5))
                    .foregroundColor(.white.opacity(0.45))
                Text("\(blocker.blockedEventCount)")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .foregroundColor(.white.opacity(0.8))
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 10)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.045))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }

    private var hudDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.14))
            .frame(width: 1, height: 14)
    }

    private var keyboardGridView: some View {
        VStack(spacing: 6) {
            ForEach(0..<Self.keyboardRows.count, id: \.self) { rowIndex in
                keyboardRowView(rowIndex: rowIndex)
            }
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color.black.opacity(0.55))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func keyboardRowView(rowIndex: Int) -> some View {
        let row = Self.keyboardRows[rowIndex]
        return HStack(spacing: 6) {
            ForEach(row) { key in
                keyCellView(key: key, isFunctionRow: rowIndex == 0)
            }
        }
    }

    @ViewBuilder
    private func keyCellView(key: KeySpec, isFunctionRow: Bool) -> some View {
        let cellWidth: CGFloat = key.width * 44.0 + (key.width - 1.0) * 6.0
        let cellHeight: CGFloat = isFunctionRow ? 30.0 : 42.0

        if let bottomLabel = key.stackedBottomLabel {
            VStack(spacing: 3) {
                singleKeyCap(label: key.label, codes: key.codes, width: cellWidth, height: 19.5, fontSize: 9.5)
                singleKeyCap(label: bottomLabel, codes: key.stackedBottomCodes, width: cellWidth, height: 19.5, fontSize: 9.5)
            }
            .frame(width: cellWidth, height: cellHeight)
        } else if key.id.hasSuffix("arrowL") || key.id.hasSuffix("arrowR") {
            VStack(spacing: 0) {
                Spacer(minLength: 0)
                singleKeyCap(label: key.label, codes: key.codes, width: cellWidth, height: 19.5, fontSize: 10)
            }
            .frame(width: cellWidth, height: cellHeight)
        } else {
            let fontSize: CGFloat = key.label.count > 2 ? 10 : 12
            singleKeyCap(label: key.label, codes: key.codes, width: cellWidth, height: cellHeight, fontSize: fontSize)
        }
    }

    private func singleKeyCap(label: String, codes: [Int], width: CGFloat, height: CGFloat, fontSize: CGFloat) -> some View {
        let isCleaned = !codes.isEmpty && codes.contains { blocker.cleanedKeyCodes.contains($0) }
        let fillColor = isCleaned ? Color.mint.opacity(0.26) : Color.white.opacity(0.032)
        let strokeColor = isCleaned ? Color.mint.opacity(0.8) : Color.white.opacity(0.09)
        let textColor = isCleaned ? Color.mint : Color.white.opacity(0.34)

        return RoundedRectangle(cornerRadius: height < 24 ? 5 : 7, style: .continuous)
            .fill(fillColor)
            .overlay(
                RoundedRectangle(cornerRadius: height < 24 ? 5 : 7, style: .continuous)
                    .stroke(strokeColor, lineWidth: 1)
            )
            .overlay(
                Text(label)
                    .font(.system(size: fontSize, weight: .semibold, design: .rounded))
                    .foregroundColor(textColor)
            )
            .shadow(color: isCleaned ? Color.mint.opacity(0.18) : .clear, radius: 6)
            .frame(width: width, height: height)
            .animation(.easeOut(duration: 0.16), value: isCleaned)
    }

    private var trackpadAndMouseDeck: some View {
        ZStack {
            trackpadBoxView

            HStack {
                Spacer()
                mouseIndicatorPill
            }
        }
    }

    private var trackpadBoxView: some View {
        let padWidth: CGFloat = 296
        let padHeight: CGFloat = 164
        let padInset: CGFloat = 6
        let doneCount = blocker.trackpadZonesCleaned.count
        let totalZones = InputBlocker.trackpadTotalZones
        let allZonesCleaned = doneCount == totalZones
        let borderColor = allZonesCleaned ? Color.mint.opacity(0.85) : Color.white.opacity(0.11)
        let labelColor = doneCount == 0 ? Color.white.opacity(0.32) : Color.mint.opacity(0.95)

        return ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(Color.black.opacity(0.48))

            VStack(spacing: 2.5) {
                ForEach(0..<InputBlocker.trackpadRows, id: \.self) { r in
                    trackpadRowView(row: r)
                }
            }
            .padding(padInset)

            // Live 1:1 physical finger/cloth touch indicators
            ForEach(0..<blocker.activeTrackpadTouches.count, id: \.self) { idx in
                let pt = blocker.activeTrackpadTouches[idx]
                let innerW = padWidth - padInset * 2
                let innerH = padHeight - padInset * 2
                Circle()
                    .fill(Color.cyan.opacity(0.85))
                    .frame(width: 14, height: 14)
                    .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                    .shadow(color: Color.cyan, radius: 6)
                    .position(
                        x: padInset + pt.x * innerW,
                        y: padInset + pt.y * innerH
                    )
            }

            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke(borderColor, lineWidth: 1)

            VStack(spacing: 2) {
                Text("Touchpad")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(labelColor)
                Text("\(doneCount)/\(totalZones) bölge")
                    .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                    .foregroundColor(labelColor.opacity(0.8))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.62))
                    .overlay(
                        Capsule()
                            .stroke(Color.white.opacity(0.08), lineWidth: 0.8)
                    )
            )
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(width: padWidth, height: padHeight)
    }

    private func trackpadRowView(row: Int) -> some View {
        HStack(spacing: 2.5) {
            ForEach(0..<InputBlocker.trackpadCols, id: \.self) { col in
                trackpadZoneCell(zone: row * InputBlocker.trackpadCols + col)
            }
        }
    }

    private func trackpadZoneCell(zone: Int) -> some View {
        let cleaned = blocker.trackpadZonesCleaned.contains(zone)
        return RoundedRectangle(cornerRadius: 4, style: .continuous)
            .fill(cleaned ? Color.mint.opacity(0.30) : Color.white.opacity(0.024))
            .overlay(
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .stroke(cleaned ? Color.mint.opacity(0.52) : Color.white.opacity(0.03), lineWidth: 0.6)
            )
            .animation(.easeOut(duration: 0.14), value: cleaned)
    }

    private var mouseIndicatorPill: some View {
        let cleaned = blocker.mouseButtonsCleaned
        let tint: Color = cleaned ? .mint : .white.opacity(0.35)

        return HStack(spacing: 8) {
            Image(systemName: "computermouse.fill")
                .font(.system(size: 15))
                .foregroundColor(tint)

            VStack(alignment: .leading, spacing: 1) {
                Text("Mouse Tuşları")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(cleaned ? .mint : .white.opacity(0.45))
                Text(cleaned ? "Temizlendi ✓" : "Kilitli")
                    .font(.system(size: 10))
                    .foregroundColor(cleaned ? .mint.opacity(0.8) : .white.opacity(0.3))
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(cleaned ? Color.mint.opacity(0.14) : Color.white.opacity(0.025))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(cleaned ? Color.mint.opacity(0.6) : Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    // MARK: - Subtle Bottom Exit Hint Pill

    private var bottomExitPill: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.mint)
                    .frame(width: 6.5, height: 6.5)
                Text("Temizlik Modu")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
            }

            if let rem = blocker.remainingSeconds {
                Text("•").opacity(0.35)
                Text(formatTime(rem))
                    .font(.system(size: 12.5, weight: .semibold, design: .monospaced))
            }

            Text("•").opacity(0.35)

            HStack(spacing: 6) {
                Text("Çıkış:")
                    .font(.system(size: 12))
                    .opacity(0.75)
                miniOverlayKeycap("esc", lightBg: false)
                Text("2 sn basılı tutun veya")
                    .font(.system(size: 12))
                miniOverlayKeycap("Sol ⌘", lightBg: false)
                Text("+")
                    .font(.system(size: 11))
                miniOverlayKeycap("Sağ ⌘", lightBg: false)
            }
        }
        .foregroundColor(.white.opacity(0.78))
        .padding(.horizontal, 18)
        .padding(.vertical, 9)
        .background(
            Capsule()
                .fill(Color.white.opacity(0.06))
                .overlay(
                    Capsule()
                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                )
        )
    }

    private func miniOverlayKeycap(_ text: String, lightBg: Bool) -> some View {
        let fill = lightBg ? Color.black.opacity(0.1) : Color.white.opacity(0.09)
        let stroke = lightBg ? Color.black.opacity(0.22) : Color.white.opacity(0.18)

        return Text(text)
            .font(.system(size: 10.5, weight: .bold, design: .rounded))
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .fill(fill)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .stroke(stroke, lineWidth: 0.8)
                    )
            )
    }

    // MARK: - Hold-to-Unlock Circular Ring

    private var unlockProgressModal: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.12), lineWidth: 7)
                    .frame(width: 102, height: 102)

                Circle()
                    .trim(from: 0, to: CGFloat(blocker.unlockHoldProgress))
                    .stroke(
                        LinearGradient(
                            colors: blocker.justUnlocked ? [.mint, .green] : [.cyan, .mint],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 7, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 102, height: 102)

                if blocker.justUnlocked {
                    Image(systemName: "checkmark")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundColor(.mint)
                } else {
                    Text("%\(Int(blocker.unlockHoldProgress * 100))")
                        .font(.system(size: 21, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                }
            }

            Text(blocker.justUnlocked ? "Kilit Açıldı" : blocker.unlockHoldLabel)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.92))
        }
        .padding(.horizontal, 36)
        .padding(.vertical, 28)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(Color(red: 0.06, green: 0.08, blue: 0.12).opacity(0.96))
                .overlay(
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.cyan.opacity(0.28), lineWidth: 1)
                )
                .shadow(color: Color.black.opacity(0.45), radius: 24)
        )
    }

    private func formatTime(_ totalSeconds: Int) -> String {
        let m = totalSeconds / 60
        let s = totalSeconds % 60
        return String(format: "%02d:%02d", m, s)
    }
}
