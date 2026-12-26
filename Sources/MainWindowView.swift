import SwiftUI

struct MainWindowView: View {
    @ObservedObject var blocker: InputBlocker
    @Namespace private var timerAnimation
    @Namespace private var reminderAnimation

    var body: some View {
        ZStack {
            backgroundLayer

            VStack(spacing: 16) {
                topStatusRow
                    .padding(.top, 6)

                headerSection

                if !blocker.isAccessibilityGranted {
                    accessibilityCalloutCard
                }

                if let errorMessage = blocker.errorMessage {
                    errorBanner(errorMessage)
                }

                modeSelectionSection

                if blocker.screenMode == .inspectionLight {
                    inspectionColorBar
                } else if blocker.screenMode == .transparentLock {
                    transparentDelayBar
                }

                physicalChecklistSection

                timersAndRemindersRow

                exitGuideCard

                startCleaningButton
                    .padding(.top, 2)
            }
            .padding(.horizontal, 26)
            .padding(.top, 10)
            .padding(.bottom, 22)
        }
        .frame(width: 600)
        .fixedSize(horizontal: false, vertical: true)
        .preferredColorScheme(.dark)
        .onAppear {
            blocker.refreshReminderState()
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                blocker.pulseReady = true
            }
        }
    }

    // MARK: - Ambient Background

    private var backgroundLayer: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.05, green: 0.07, blue: 0.11),
                    Color(red: 0.07, green: 0.09, blue: 0.14),
                    Color(red: 0.04, green: 0.06, blue: 0.09)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Circle()
                .fill(Color.cyan.opacity(0.13))
                .frame(width: 280, height: 280)
                .blur(radius: 80)
                .offset(x: -180, y: -200)

            Circle()
                .fill(Color.mint.opacity(0.09))
                .frame(width: 250, height: 250)
                .blur(radius: 85)
                .offset(x: 190, y: 180)
        }
        .ignoresSafeArea()
    }

    // MARK: - Top Status & Last Cleaned Badges

    private var topStatusRow: some View {
        HStack(spacing: 10) {
            Spacer()
            lastCleanedPill
            statusPill
        }
    }

    private var lastCleanedPill: some View {
        let overdue = blocker.isCleaningOverdue
        let tint: Color = overdue ? .orange : .cyan

        return HStack(spacing: 6) {
            Image(systemName: overdue ? "bell.badge.fill" : "clock.arrow.circlepath")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundColor(tint)

            Text(blocker.lastCleanedSummary)
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(overdue ? .orange : .white.opacity(0.75))
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(overdue ? Color.orange.opacity(0.14) : Color.white.opacity(0.05))
                .overlay(
                    Capsule()
                        .stroke(overdue ? Color.orange.opacity(0.38) : Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }

    private var statusPill: some View {
        let ready = blocker.isAccessibilityGranted
        let tint: Color = ready ? .mint : .orange

        return HStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(tint.opacity(0.35))
                    .frame(width: 12, height: 12)
                    .scaleEffect(blocker.pulseReady ? 1.25 : 0.85)
                Circle()
                    .fill(tint)
                    .frame(width: 6.5, height: 6.5)
            }

            Text(ready ? "Kilit Hazır" : "İzin Bekleniyor")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundColor(tint)
        }
        .padding(.horizontal, 11)
        .padding(.vertical, 5)
        .background(
            Capsule()
                .fill(tint.opacity(0.12))
                .overlay(
                    Capsule()
                        .stroke(tint.opacity(0.28), lineWidth: 1)
                )
        )
    }

    private var headerSection: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.08, green: 0.68, blue: 0.88),
                                Color(red: 0.07, green: 0.36, blue: 0.78)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 56, height: 56)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [.white.opacity(0.45), .white.opacity(0.08)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: Color.cyan.opacity(0.28), radius: 14, y: 5)

                Image(systemName: "keyboard.fill")
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundColor(.white.opacity(0.95))
                    .offset(y: 4)

                Image(systemName: "sparkles")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(Color(red: 0.55, green: 1.0, blue: 0.86))
                    .offset(x: 13, y: -12)
            }

            VStack(alignment: .leading, spacing: 3) {
                Text("TemizMac")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Text("Mac'inizi silerken veya film izlerken klavye, mouse ve touchpad'i tek tıkla kilitleyin.")
                    .font(.system(size: 12.5))
                    .foregroundColor(.white.opacity(0.62))
            }

            Spacer(minLength: 0)
        }
    }

    private func sectionLabel(title: String, icon: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.cyan.opacity(0.85))
            Text(title)
                .font(.system(size: 10.5, weight: .bold, design: .rounded))
                .tracking(0.75)
                .foregroundColor(.white.opacity(0.5))
        }
    }

    // MARK: - 3-Column Visual Mode Cards

    private var modeSelectionSection: some View {
        VStack(alignment: .leading, spacing: 9) {
            sectionLabel(title: "KİLİT & EKRAN MODU", icon: "sparkles.rectangle.stack")

            HStack(spacing: 10) {
                ForEach(ScreenMode.allCases) { mode in
                    visualModeCard(mode)
                }
            }
        }
    }

    private func visualModeCard(_ mode: ScreenMode) -> some View {
        let isSelected = blocker.screenMode == mode
        let isHovered = blocker.hoveredMode == mode

        return Button(action: {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                blocker.screenMode = mode
            }
        }) {
            VStack(alignment: .leading, spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Color.black.opacity(0.75))
                        .overlay(
                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                .stroke(Color.white.opacity(0.08), lineWidth: 1)
                        )

                    modePreviewGraphic(mode: mode, active: isSelected)
                }
                .frame(height: 64)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 4) {
                        Text(mode.rawValue)
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .lineLimit(1)

                        Spacer(minLength: 2)

                        modeRadioDot(isSelected: isSelected)
                    }

                    Text(mode.subtitle)
                        .font(.system(size: 10.8))
                        .foregroundColor(.white.opacity(0.55))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(modeCardBackground(isSelected: isSelected, isHovered: isHovered))
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.15)) {
                blocker.hoveredMode = hovering ? mode : (blocker.hoveredMode == mode ? nil : blocker.hoveredMode)
            }
        }
    }

    private func modeRadioDot(isSelected: Bool) -> some View {
        ZStack {
            Circle()
                .stroke(isSelected ? Color.cyan : Color.white.opacity(0.22), lineWidth: 1.5)
                .frame(width: 15, height: 15)

            if isSelected {
                Circle()
                    .fill(Color.cyan)
                    .frame(width: 8, height: 8)
            }
        }
    }

    private func modeCardBackground(isSelected: Bool, isHovered: Bool) -> some View {
        let fill = isSelected ? Color.cyan.opacity(0.11) : Color.white.opacity(isHovered ? 0.065 : 0.038)
        let borderColors: [Color] = isSelected
            ? [Color.cyan.opacity(0.85), Color.mint.opacity(0.55)]
            : [Color.white.opacity(isHovered ? 0.18 : 0.09), Color.white.opacity(0.05)]

        return RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(fill)
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(
                        LinearGradient(
                            colors: borderColors,
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: isSelected ? 1.5 : 1
                    )
            )
    }

    @ViewBuilder
    private func modePreviewGraphic(mode: ScreenMode, active: Bool) -> some View {
        switch mode {
        case .keyboardMap:
            miniKeyboardIllustration(active: active)
        case .inspectionLight:
            miniInspectionIllustration(active: active)
        case .transparentLock:
            miniTransparentIllustration(active: active)
        }
    }

    private func miniKeyboardIllustration(active: Bool) -> some View {
        let litPattern: [[Bool]] = [
            [true, true, false, false, true, false],
            [false, true, true, true, false, false],
            [false, false, true, true, false, false]
        ]

        return VStack(spacing: 3.5) {
            ForEach(0..<3, id: \.self) { r in
                HStack(spacing: 3.5) {
                    ForEach(0..<6, id: \.self) { c in
                        let lit = litPattern[r][c]
                        RoundedRectangle(cornerRadius: 2, style: .continuous)
                            .fill(lit ? Color.mint.opacity(active ? 0.7 : 0.42) : Color.white.opacity(0.11))
                            .frame(width: r == 2 && c == 2 ? 24 : 12, height: 8)
                    }
                }
            }
            RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                .fill(Color.mint.opacity(active ? 0.35 : 0.2))
                .frame(width: 34, height: 11)
        }
    }

    private func miniInspectionIllustration(active: Bool) -> some View {
        HStack(spacing: 0) {
            Color.black
            Color(white: 0.94)
            Color(white: 0.52)
        }
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .padding(4)
        .overlay(
            Image(systemName: "sparkle.magnifyingglass")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(active ? .cyan : .black.opacity(0.7))
                .padding(6)
                .background(Circle().fill(Color.black.opacity(0.55)))
        )
    }

    private func miniTransparentIllustration(active: Bool) -> some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.indigo.opacity(0.38),
                    Color.cyan.opacity(0.22)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            .padding(4)

            HStack(spacing: 8) {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(active ? .mint : .white.opacity(0.65))
                Image(systemName: "play.tv.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(active ? .cyan : .white.opacity(0.65))
            }
        }
    }

    // MARK: - Inspection Light Color Selector Sub-Bar

    private var inspectionColorBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                ForEach(InspectionColor.allCases) { color in
                    inspectionSwatchButton(color)
                }
            }

            Spacer()

            Text("Kilitliyken geçiş: Sol ⇧ + Sağ ⇧")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.5))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.cyan.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.cyan.opacity(0.25), lineWidth: 1)
                )
        )
    }

    private func inspectionSwatchButton(_ color: InspectionColor) -> some View {
        let selected = blocker.inspectionColor == color
        let swatchFill: Color = {
            switch color {
            case .black: return .black
            case .white: return .white
            case .gray: return Color(white: 0.5)
            }
        }()

        return Button(action: {
            blocker.inspectionColor = color
        }) {
            HStack(spacing: 6) {
                Circle()
                    .fill(swatchFill)
                    .frame(width: 12, height: 12)
                    .overlay(Circle().stroke(Color.white.opacity(0.45), lineWidth: 1))

                Text(color.rawValue)
                    .font(.system(size: 11.5, weight: selected ? .bold : .medium, design: .rounded))
                    .foregroundColor(selected ? .white : .white.opacity(0.65))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(selected ? Color.cyan.opacity(0.28) : Color.white.opacity(0.05))
                    .overlay(
                        Capsule()
                            .stroke(selected ? Color.cyan.opacity(0.7) : Color.white.opacity(0.1), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Transparent Lock Start Delay Sub-Bar

    private var transparentDelayBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "hourglass")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.mint)
                Text("Kilit Gecikmesi:")
                    .font(.system(size: 11.5, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.85))
            }
            .fixedSize()

            HStack(spacing: 6) {
                ForEach(TransparentLockDelay.allCases) { delay in
                    transparentDelayButton(delay)
                }
            }
            .fixedSize()

            Spacer(minLength: 6)

            Text("Video / uygulama açma süresi")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.white.opacity(0.45))
                .lineLimit(1)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.mint.opacity(0.07))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(Color.mint.opacity(0.26), lineWidth: 1)
                )
        )
    }

    private func transparentDelayButton(_ delay: TransparentLockDelay) -> some View {
        let selected = blocker.transparentLockDelay == delay

        return Button(action: {
            blocker.transparentLockDelay = delay
        }) {
            Text(delay.title)
                .font(.system(size: 11.5, weight: selected ? .bold : .medium, design: .rounded))
                .foregroundColor(selected ? .white : .white.opacity(0.68))
                .fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(selected ? Color.mint.opacity(0.30) : Color.white.opacity(0.05))
                        .overlay(
                            Capsule()
                                .stroke(selected ? Color.mint.opacity(0.75) : Color.white.opacity(0.1), lineWidth: 1)
                        )
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Camera & Port Mini Checklist

    private var physicalChecklistSection: some View {
        let doneCount = blocker.checkedPhysicalItems.count
        let totalCount = PhysicalCheckItem.allCases.count
        let highlighted = blocker.highlightChecklistAfterClean && doneCount < totalCount

        return VStack(alignment: .leading, spacing: 9) {
            HStack {
                sectionLabel(title: "KAMERA & PORT KONTROL LİSTESİ", icon: "checklist")

                if highlighted {
                    Text("• Son dokunuşları unutmayın!")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.mint)
                }

                Spacer()

                Text("\(doneCount)/\(totalCount)")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(doneCount == totalCount ? .mint : .white.opacity(0.45))

                if doneCount > 0 {
                    Button(action: {
                        blocker.resetPhysicalChecklist()
                    }) {
                        Text("Sıfırla")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.cyan.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }
            }

            HStack(spacing: 8) {
                ForEach(PhysicalCheckItem.allCases) { item in
                    checklistChip(item)
                }
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(highlighted ? Color.mint.opacity(0.06) : Color.white.opacity(0.03))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            highlighted ? Color.mint.opacity(0.42) : Color.white.opacity(0.08),
                            lineWidth: 1
                        )
                )
        )
    }

    private func checklistChip(_ item: PhysicalCheckItem) -> some View {
        let checked = blocker.checkedPhysicalItems.contains(item.rawValue)

        return Button(action: {
            withAnimation(.easeOut(duration: 0.16)) {
                blocker.togglePhysicalItem(item)
            }
        }) {
            HStack(spacing: 6) {
                Image(systemName: checked ? "checkmark.circle.fill" : item.iconName)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(checked ? .mint : .white.opacity(0.55))

                Text(item.rawValue)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(checked ? .mint : .white.opacity(0.78))
                    .lineLimit(1)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 7)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(checked ? Color.mint.opacity(0.16) : Color.black.opacity(0.26))
                    .overlay(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .stroke(checked ? Color.mint.opacity(0.55) : Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Auto-Unlock Duration & Cleaning Reminder Row

    private var timersAndRemindersRow: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                sectionLabel(title: "OTOMATİK KİLİT AÇMA", icon: "timer")
                if blocker.screenMode == .transparentLock {
                    transparentUnlimitedDurationBadge
                } else {
                    customDurationPicker
                }
            }
            .frame(maxWidth: .infinity)

            VStack(alignment: .leading, spacing: 7) {
                sectionLabel(title: "TEMİZLİK HATIRLATICISI", icon: "bell")
                customReminderPicker
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var transparentUnlimitedDurationBadge: some View {
        HStack(spacing: 7) {
            Image(systemName: "infinity")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.mint)
            Text("Şeffaf Kilit'te Süresiz (Siz çıkana kadar)")
                .font(.system(size: 11.2, weight: .semibold, design: .rounded))
                .foregroundColor(.white.opacity(0.82))
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 8)
        .background(pickerContainerBackground)
    }

    private var customDurationPicker: some View {
        HStack(spacing: 4) {
            ForEach(AutoUnlockDuration.allCases) { duration in
                durationSegmentButton(duration)
            }
        }
        .padding(3.5)
        .background(pickerContainerBackground)
    }

    private func durationSegmentButton(_ duration: AutoUnlockDuration) -> some View {
        let selected = blocker.autoUnlockDuration == duration

        return Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                blocker.autoUnlockDuration = duration
            }
        }) {
            Text(duration.title)
                .font(.system(size: 11.5, weight: selected ? .bold : .medium, design: .rounded))
                .foregroundColor(selected ? .white : .white.opacity(0.55))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6.5)
                .background(
                    ZStack {
                        if selected {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.cyan.opacity(0.32))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(Color.cyan.opacity(0.55), lineWidth: 1)
                                )
                                .matchedGeometryEffect(id: "durationPill", in: timerAnimation)
                        }
                    }
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var customReminderPicker: some View {
        HStack(spacing: 4) {
            ForEach(ReminderInterval.allCases) { interval in
                reminderSegmentButton(interval)
            }
        }
        .padding(3.5)
        .background(pickerContainerBackground)
    }

    private func reminderSegmentButton(_ interval: ReminderInterval) -> some View {
        let selected = blocker.reminderInterval == interval

        return Button(action: {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                blocker.reminderInterval = interval
            }
        }) {
            Text(interval.title)
                .font(.system(size: 11.5, weight: selected ? .bold : .medium, design: .rounded))
                .foregroundColor(selected ? .white : .white.opacity(0.55))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6.5)
                .background(
                    ZStack {
                        if selected {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(Color.mint.opacity(0.28))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .stroke(Color.mint.opacity(0.55), lineWidth: 1)
                                )
                                .matchedGeometryEffect(id: "reminderPill", in: reminderAnimation)
                        }
                    }
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var pickerContainerBackground: some View {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
            .fill(Color.white.opacity(0.04))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
    }

    // MARK: - Visual Keycap Exit Guide Card

    private var exitGuideCard: some View {
        HStack(spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: "lock.open.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.mint)
                Text("Çıkış:")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.88))
            }

            HStack(spacing: 7) {
                keycapBadge("esc", width: 38)
                Text("tek başına 2 sn")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
            }

            Text("veya")
                .font(.system(size: 11))
                .foregroundColor(.white.opacity(0.35))

            HStack(spacing: 5) {
                keycapBadge("⌘", sub: "Sol", width: 30)
                Text("+")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(.white.opacity(0.4))
                keycapBadge("⌘", sub: "Sağ", width: 30)
                Text("1.5 sn basılı tut")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.75))
            }

            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.white.opacity(0.035))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }

    private func keycapBadge(_ label: String, sub: String? = nil, width: CGFloat = 30) -> some View {
        VStack(spacing: 0) {
            Text(label)
                .font(.system(size: 11.5, weight: .bold, design: .rounded))
                .foregroundColor(.white.opacity(0.92))
            if let sub = sub {
                Text(sub)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundColor(.cyan.opacity(0.85))
            }
        }
        .frame(width: width, height: 28)
        .background(
            ZStack {
                RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                    .fill(Color(white: 0.13))
                    .offset(y: 1.5)

                RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [Color(white: 0.24), Color(white: 0.17)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                            .stroke(Color.white.opacity(0.22), lineWidth: 0.8)
                    )
            }
        )
    }

    // MARK: - Accessibility & Error Cards

    private var accessibilityCalloutCard: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.orange.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: "hand.raised.shield.fill")
                    .foregroundColor(.orange)
                    .font(.system(size: 16, weight: .semibold))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Erişilebilirlik İzni Gerekli")
                    .font(.system(size: 12.5, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("Sistem Ayarları > Erişilebilirlik listesinden TemizMac'i etkinleştirin.")
                    .font(.system(size: 11.5))
                    .foregroundColor(.white.opacity(0.68))
            }

            Spacer()

            HStack(spacing: 8) {
                Button(action: {
                    blocker.resetAndRequestAccessibilityPermission()
                }) {
                    Text("Kaydı Yenile")
                        .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.88))
                        .padding(.horizontal, 11)
                        .padding(.vertical, 7)
                        .background(
                            Capsule()
                                .fill(Color.white.opacity(0.1))
                                .overlay(
                                    Capsule()
                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                )
                        )
                }
                .buttonStyle(.plain)

                Button(action: {
                    blocker.requestAccessibilityPermission()
                }) {
                    Text("Ayarları Aç")
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .foregroundColor(.black)
                        .padding(.horizontal, 13)
                        .padding(.vertical, 7)
                        .background(
                            Capsule()
                                .fill(
                                    LinearGradient(
                                        colors: [Color.orange, Color.yellow.opacity(0.9)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .fill(Color.orange.opacity(0.11))
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(Color.orange.opacity(0.35), lineWidth: 1)
                )
        )
    }

    private func errorBanner(_ message: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)
            Text(message)
                .font(.system(size: 11.5))
                .foregroundColor(.white.opacity(0.9))
            Spacer()
        }
        .padding(10)
        .background(
            RoundedRectangle(cornerRadius: 11, style: .continuous)
                .fill(Color.orange.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                        .stroke(Color.orange.opacity(0.35), lineWidth: 1)
                )
        )
    }

    // MARK: - Primary Hero Button

    private var primaryButtonTitle: String {
        if blocker.isPreparingLock {
            return "Kilit Başlatılıyor..."
        }
        switch blocker.screenMode {
        case .keyboardMap:
            return "Temizlik Modunu Başlat"
        case .inspectionLight:
            return "Ekran Kontrol Işığını & Kilidi Başlat"
        case .transparentLock:
            let delaySec = blocker.transparentLockDelay.rawValue
            if delaySec > 0 {
                return "Şeffaf Kilidi Başlat (\(delaySec) sn sonra kilitlenir)"
            }
            return "Şeffaf Kilidi Başlat (Kedi & Film Modu)"
        }
    }

    private var primaryButtonIcon: String {
        if blocker.isPreparingLock { return "hourglass" }
        switch blocker.screenMode {
        case .keyboardMap: return "sparkles"
        case .inspectionLight: return "sun.max.fill"
        case .transparentLock: return "pawprint.fill"
        }
    }

    private var startCleaningButton: some View {
        let ready = blocker.isAccessibilityGranted

        return Button(action: {
            blocker.startCleaningMode()
        }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.2))
                        .frame(width: 30, height: 30)
                    Image(systemName: primaryButtonIcon)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.white)
                }

                Text(primaryButtonTitle)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)

                Spacer()

                HStack(spacing: 3) {
                    ForEach(["⌃", "⌥", "⌘", "L"], id: \.self) { k in
                        Text(k)
                            .font(.system(size: 10.5, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))
                            .frame(width: 20, height: 20)
                            .background(
                                RoundedRectangle(cornerRadius: 5, style: .continuous)
                                    .fill(Color.black.opacity(0.26))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                                            .stroke(Color.white.opacity(0.22), lineWidth: 0.7)
                                    )
                            )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            ready
                                ? LinearGradient(
                                    colors: [
                                        Color(red: 0.05, green: 0.52, blue: 0.92),
                                        Color(red: 0.06, green: 0.74, blue: 0.78)
                                    ],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                                : LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.1)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                        )

                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [.white.opacity(0.45), .white.opacity(0.1)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1
                        )
                }
            )
            .shadow(
                color: ready ? Color.cyan.opacity(blocker.isStartHovered ? 0.36 : 0.22) : .clear,
                radius: blocker.isStartHovered ? 16 : 10,
                y: 4
            )
            .scaleEffect(blocker.isStartHovered ? 1.008 : 1.0)
        }
        .buttonStyle(.plain)
        .disabled(blocker.isPreparingLock)
        .onHover { hovering in
            withAnimation(.easeOut(duration: 0.16)) {
                blocker.isStartHovered = hovering
            }
        }
    }
}
