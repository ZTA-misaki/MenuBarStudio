import SwiftUI
import AppKit

struct SpacingPage: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                header
                if !model.accessibilityTrusted {
                    AccessibilityPermissionCard()
                }
                MenuBarPreview(spacing: model.spacing, padding: model.padding)
                    // Decorative only. Its oversized blurred glow circles /
                    // shadow can otherwise extend over the permission card
                    // above and swallow mouse clicks on those buttons.
                    .allowsHitTesting(false)
                slidersCard
                applyCard
                footnote
            }
            .padding(.horizontal, 28)
            .padding(.top, 12)
            .padding(.bottom, 22)
            .frame(maxWidth: 860, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text("图标间距".localized)
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("拖动滑块，实时调整第三方菜单栏图标之间的空隙。".localized)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 12)
            HStack(spacing: 6) {
                Circle()
                    .fill(Theme.green)
                    .frame(width: 6, height: 6)
                Text("拖动即预览".localized)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(.horizontal, 10)
            .frame(height: 26)
            .background(Capsule().fill(Color.white.opacity(0.055)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
        }
    }

    // MARK: Sliders

    private var slidersCard: some View {
        GlassCard(padding: 18) {
            VStack(alignment: .leading, spacing: 14) {
                spacingRow
                Rectangle().fill(Color.white.opacity(0.065)).frame(height: 1)
                paddingRow
            }
        }
    }

    private var spacingRow: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Image(systemName: "arrow.left.and.right")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.accentA)
                        Text("图标间距".localized)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    Text("图标之间的空隙。数值越大，排列越舒展。".localized)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 8)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(Int(model.spacing))")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.accentGradient)
                        .contentTransition(.numericText())
                    Text("pt")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            GradientSlider(
                value: Binding(
                    get: { model.spacing },
                    set: { model.setSpacing($0) }
                ),
                range: 0...16,
                step: 1,
                colors: [Theme.accentA, Theme.accentB],
                label: "图标间距".localized
            ) { editing in
                if !editing {
                    model.endSliderEditing()
                }
            }
            .accessibilityIdentifier("spacing-slider")

            tickRow(values: [0, 4, 8, 12, 16], current: Int(model.spacing))
        }
    }

    private var paddingRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 7) {
                        Image(systemName: "rectangle.dashed")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Theme.accentC)
                        Text("选中边距".localized)
                            .font(.system(size: 13.5, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    Text("图标选中或悬停区域的留白，也会让图标之间更宽松。".localized)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer(minLength: 8)
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text("\(Int(model.padding))")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.accentC)
                        .contentTransition(.numericText())
                    Text("pt")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            GradientSlider(
                value: Binding(
                    get: { model.padding },
                    set: { model.setPadding($0) }
                ),
                range: 0...16,
                step: 1,
                colors: [Theme.accentC, Theme.accentA],
                label: "选中边距".localized
            ) { editing in
                if !editing {
                    model.endSliderEditing()
                }
            }
            .accessibilityIdentifier("padding-slider")

            tickRow(values: [0, 4, 8, 12, 16], current: Int(model.padding))
        }
    }

    private func tickRow(values: [Int], current: Int) -> some View {
        HStack(spacing: 0) {
            ForEach(Array(values.enumerated()), id: \.offset) { index, value in
                Text("\(value)")
                    .font(.system(size: 9.5, weight: .medium, design: .rounded))
                    .foregroundStyle(abs(current - value) <= 1 ? Theme.textSecondary : Theme.textTertiary)
                    .monospacedDigit()
                if index < values.count - 1 {
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.horizontal, 9)
        .padding(.top, -2)
    }

    // MARK: Apply card

    private var applyCard: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 12) {
                    statusIcon
                    VStack(alignment: .leading, spacing: 2) {
                        Text(statusTitle)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(model.spacingSummaryText)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    HStack(spacing: 8) {
                        Button("恢复初始值".localized) {
                            model.resetSpacingToInitial()
                        }
                        .buttonStyle(SoftButtonStyle())
                        .disabled(isAtInitial)
                        .opacity(isAtInitial ? 0.45 : 1)
                .help(L10n.f("恢复为首次打开应用时的间距（%1$d pt / %2$d pt）", model.initialSpacing, model.initialPadding))
                        .accessibilityIdentifier("reset-spacing")

                        Button {
                            model.applySpacingNow()
                        } label: {
                            HStack(spacing: 5) {
                                if model.isSpacingBusy {
                                    ProgressView()
                                        .controlSize(.mini)
                                        .scaleEffect(0.72)
                                        .frame(width: 11, height: 11)
                                }
                                Text(model.isSpacingBusy ? "应用中…".localized : "立即应用".localized)
                            }
                        }
                        .buttonStyle(AccentButtonStyle())
                        .disabled(model.isSpacingBusy)
                        .opacity(model.isSpacingBusy ? 0.75 : 1)
                        .accessibilityIdentifier("apply-spacing")
                    }
                }

                Rectangle().fill(Color.white.opacity(0.065)).frame(height: 1)

                HStack(spacing: 9) {
                    Text("自动应用".localized)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Button {
                        model.toggleAutoApply(!model.autoApply)
                    } label: {
                        PillToggle(isOn: model.autoApply, width: 38, height: 22)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("auto-apply-toggle")
                    .accessibilityLabel("自动应用".localized)
                    .accessibilityValue(model.autoApply ? "已开启".localized : "已关闭".localized)
                    Text(model.autoApply ? "松开滑块后自动让菜单栏生效".localized : "手动点击「立即应用」后生效".localized)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textTertiary)
                    Spacer(minLength: 0)
                }

                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text("随间距重启的应用".localized)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                        Text("点击可排除，避免重启某个应用".localized)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.textTertiary)
                    }

                    if model.spacingParticipantCandidates.isEmpty {
                        Text("未检测到正在运行的第三方菜单栏应用。".localized)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.textTertiary)
                    } else {
                        FlowLayout(spacing: 8) {
                            ForEach(model.spacingParticipantCandidates) { app in
                                AppChip(
                                    app: app,
                                    included: !model.spacingExcludedBundles.contains(app.bundleID)
                                ) {
                                    model.toggleSpacingParticipation(for: app.bundleID)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private var isAtInitial: Bool {
        Int(model.spacing.rounded()) == model.initialSpacing
            && Int(model.padding.rounded()) == model.initialPadding
    }

    private var statusTitle: String {
        switch model.spacingPhase {
        case .applying: return "正在应用新间距".localized
        case .applied: return "间距已就绪".localized
        case .failed: return "部分应用未生效".localized
        case .idle: return model.pendingSpacingChange ? "有未应用的更改".localized : "间距已就绪".localized
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        ZStack {
            Circle()
                .fill(statusColor.opacity(0.15))
                .frame(width: 36, height: 36)
            switch model.spacingPhase {
            case .applying:
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.8)
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.amber)
            case .applied:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.green)
            case .idle:
                Image(systemName: model.pendingSpacingChange ? "clock.fill" : "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(model.pendingSpacingChange ? Theme.accentA : Theme.green)
            }
        }
        .frame(width: 36, height: 36)
    }

    private var statusColor: Color {
        switch model.spacingPhase {
        case .applying: return Theme.accentA
        case .failed: return Theme.amber
        case .applied: return Theme.green
        case .idle: return model.pendingSpacingChange ? Theme.accentA : Theme.green
        }
    }

    private var footnote: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 1)
                Text(model.compatibility.supportsHiding
                    ? "macOS 27 起，系统自带图标（Wi‑Fi、电池、控制中心、时钟等）的间距由系统固定；天气与输入法菜单由系统托管，不会随调节自动重启。本页调节作用于第三方应用图标；应用列表来自实时的菜单栏清单（需辅助功能权限，未授权时仅按运行状态推测）。间距设置会被系统记住；重启应用或重新登录后依然生效。\n图标很多时，间距过大可能让菜单栏出现「≪」折叠指示——减小间距或先在「隐藏图标」里收起几个图标即可。".localized
                    : "在 macOS 14–26 上，第三方应用会在重启后采用新间距；系统自带图标（Wi‑Fi、电池、控制中心、时钟等）可能要到重新登录后才更新，本应用不会重启系统代理。逐项隐藏仅 macOS 27 可用。本页调节作用于第三方应用图标；应用列表来自实时的菜单栏清单（需辅助功能权限，未授权时仅按运行状态推测）。间距设置会被系统记住。\n图标很多时，间距过大可能让菜单栏出现「≪」折叠指示——减小间距即可。".localized)
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 4)
    }
}

// MARK: - App chip

struct AppChip: View {
    let app: MenuBarApp
    let included: Bool
    let action: () -> Void

    private var _hovering = State<Bool>(wrappedValue: false)

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(nsImage: app.icon)
                    .resizable()
                    .interpolation(.high)
                    .frame(width: 17, height: 17)
                Text(app.name)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(included ? Theme.textPrimary : Theme.textTertiary)
                    .lineLimit(1)
                if app.iconCount > 1 {
                    Text("×\(app.iconCount)")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(included ? Theme.accentA.opacity(0.95) : Theme.textTertiary)
                        .help(L10n.f("该应用当前发布了 %1$d 个菜单栏图标，会一起重启", app.iconCount))
                }
                Image(systemName: included ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(included ? Theme.accentA : Theme.textTertiary)
            }
            .padding(.horizontal, 9)
            .frame(height: 28)
            .background(
                Capsule()
                    .fill(included ? Theme.accentA.opacity(_hovering.wrappedValue ? 0.24 : 0.16) : Color.white.opacity(_hovering.wrappedValue ? 0.07 : 0.035))
            )
            .overlay(
                Capsule()
                    .strokeBorder(included ? Theme.accentA.opacity(0.42) : Color.white.opacity(0.08), lineWidth: 1)
            )
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .onHover { _hovering.wrappedValue = $0 }
        .help(
            (included ? L10n.f("点击后不再重启 %1$@", app.name) : L10n.f("点击后让 %1$@ 参与间距生效", app.name))
                + (app.iconCount > 1 ? L10n.f("（共 %1$d 个菜单栏图标，一起重启）", app.iconCount) : "")
        )
        .accessibilityIdentifier("spacing-chip-\(app.bundleID)")
        .accessibilityLabel(
            "\(app.name)，"
                + (app.iconCount > 0 ? L10n.f("%1$d 个图标，", app.iconCount) : "")
                + (included ? "参与间距生效".localized : "不参与间距生效".localized)
        )
    }
}

// MARK: - Preview

private struct PreviewSample {
    let symbol: String?
    let text: String?
    let isGlyph: Bool

    init(symbol: String? = nil, text: String? = nil, isGlyph: Bool = false) {
        self.symbol = symbol
        self.text = text
        self.isGlyph = isGlyph
    }
}

struct MenuBarPreview: View {
    let spacing: Double
    let padding: Double

    private var gap: CGFloat {
        6 + CGFloat(spacing) * 0.95 + CGFloat(padding) * 0.42
    }

    private let samples: [PreviewSample] = [
        PreviewSample(symbol: "chart.line.uptrend.xyaxis", text: "CPU 17%"),
        PreviewSample(symbol: "thermometer.medium", text: "46°"),
        PreviewSample(symbol: "cat.fill"),
        PreviewSample(symbol: "cloud.sun.fill", text: "0°C"),
        PreviewSample(text: "拼".localized, isGlyph: true),
    ]

    var body: some View {
        VStack(spacing: 0) {
            menuBarRow
            Spacer(minLength: 0)
            footer
        }
        .frame(maxWidth: .infinity)
        .frame(height: 156)
        .background(
            // Wallpaper-like glow behind the menu bar. GeometryReader keeps the
            // oversized glow circles from inflating the preview's layout size.
            ZStack {
                LinearGradient(
                    colors: [Color(hex: 0x14224E), Color(hex: 0x2C2460), Color(hex: 0x0F1B38)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                GeometryReader { geo in
                    Circle()
                        .fill(Color(hex: 0x5B8CFF).opacity(0.50))
                        .frame(width: 320, height: 320)
                        .blur(radius: 95)
                        .position(x: geo.size.width * 0.10, y: geo.size.height * 0.1)
                    Circle()
                        .fill(Color(hex: 0xC084FC).opacity(0.40))
                        .frame(width: 280, height: 280)
                        .blur(radius: 95)
                        .position(x: geo.size.width * 0.88, y: geo.size.height * 0.95)
                    Circle()
                        .fill(Color(hex: 0x2DD4BF).opacity(0.24))
                        .frame(width: 220, height: 220)
                        .blur(radius: 85)
                        .position(x: geo.size.width * 0.55, y: geo.size.height * 0.95)
                }
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.32), radius: 22, x: 0, y: 12)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(L10n.f("菜单栏实时预览，当前间距 %1$d 点，选中边距 %2$d 点", Int(spacing), Int(padding))))
    }

    private var menuBarRow: some View {
        HStack(spacing: 0) {
            HStack(spacing: 11) {
                Image(systemName: "apple.logo")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.95))
                Text("菜单栏工坊".localized)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.94))
                Text("文件".localized)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.68))
                Text("编辑".localized)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.68))
                Text("显示".localized)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.68))
            }
            Spacer(minLength: 10)
            HStack(spacing: gap) {
                ForEach(Array(samples.enumerated()), id: \.offset) { _, sample in
                    previewItem(sample)
                }
            }
            HStack(spacing: 10) {
                Image(systemName: "battery.75").font(.system(size: 13.5, weight: .medium))
                Image(systemName: "wifi").font(.system(size: 12, weight: .semibold))
                Image(systemName: "switch.2").font(.system(size: 12, weight: .semibold))
                Text("周三 02:56".localized).font(.system(size: 10.5, weight: .medium))
            }
            .foregroundStyle(.white.opacity(0.92))
            .padding(.leading, 14)
        }
        .padding(.horizontal, 18)
        .frame(height: 44)
        .background(Color.black.opacity(0.30))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.07)).frame(height: 1)
        }
        .overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: 5, style: .continuous)
                .fill(Color.black)
                .frame(width: 54, height: 13)
        }
    }

    @ViewBuilder
    private func previewItem(_ sample: PreviewSample) -> some View {
        if sample.isGlyph {
            Text(sample.text ?? "")
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.white.opacity(0.95))
                .frame(width: 18, height: 18)
                .background(RoundedRectangle(cornerRadius: 4, style: .continuous).fill(Color.white.opacity(0.18)))
        } else {
            HStack(spacing: 4) {
                if let symbol = sample.symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 11.5, weight: .semibold))
                }
                if let text = sample.text {
                    Text(text)
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                }
            }
            .foregroundStyle(.white.opacity(0.93))
            .fixedSize()
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                // Static dot: a repeat-forever animation inside the scroll
                // content kept invalidating the preview layers every frame,
                // which made scrolling noticeably janky.
                Circle()
                    .fill(Theme.green)
                    .frame(width: 5, height: 5)
                Text("实时预览".localized)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.90))
            }
            .padding(.horizontal, 9)
            .frame(height: 24)
            .background(Capsule().fill(Color.black.opacity(0.28)))
            .overlay(Capsule().strokeBorder(Color.white.opacity(0.11), lineWidth: 1))

            HStack(spacing: 5) {
                Circle().fill(Theme.accentA).frame(width: 5, height: 5)
                Text("第三方图标随滑块变化".localized)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.white.opacity(0.62))
            }
            .padding(.leading, 4)

            Spacer(minLength: 8)

            Image(systemName: "lock.fill")
                .font(.system(size: 8.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.45))
            Text("系统图标间距由 macOS 固定".localized)
                .font(.system(size: 10.5))
                .foregroundStyle(.white.opacity(0.55))
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 13)
        .padding(.top, 8)
    }
}
