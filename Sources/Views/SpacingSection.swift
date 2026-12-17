import SwiftUI
import AppKit

/// Icon spacing, what used to be a full "Spacing" page.  The menu bar updates
/// live, so there is no mock "live preview" widget any more: adjust the
/// slider and watch the real menu bar.
struct SpacingSection: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        GlassCard(padding: 18, tint: Theme.accentA) {
            VStack(alignment: .leading, spacing: 14) {
                titleRow
                spacingRow
                statusAndActions
                Rectangle().fill(Color.white.opacity(0.065)).frame(height: 1)
                autoApplyRow
                participants
                footnote
            }
        }
    }

    // MARK: Title

    private var titleRow: some View {
        HStack(alignment: .center, spacing: 10) {
            IconBadge(symbol: "arrow.left.and.right", tint: Theme.accentA, size: 32)
            VStack(alignment: .leading, spacing: 2) {
                Text("图标间距".localized)
                    .font(.system(size: 16.5, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text("拖动滑块，实时调整第三方菜单栏图标之间的空隙。".localized)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(Int(model.spacing))")
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.accentGradient)
                    .contentTransition(.numericText())
                Text("pt")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    // MARK: Slider

    private var spacingRow: some View {
        VStack(alignment: .leading, spacing: 9) {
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
            .accessibilityLabel(Text(L10n.f("图标间距滑块，当前 %1$d 点", Int(model.spacing))))

            tickRow(values: [0, 4, 8, 12, 16], current: Int(model.spacing))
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

    // MARK: Status + actions

    private var statusAndActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 9) {
                statusIcon
                VStack(alignment: .leading, spacing: 2) {
                    Text(statusTitle)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(model.spacingSummaryText)
                        .font(.system(size: 10.5))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 8) {
                Button("恢复初始值".localized) {
                    model.resetSpacingToInitial()
                }
                .buttonStyle(SoftButtonStyle())
                .disabled(isAtInitial)
                .opacity(isAtInitial ? 0.45 : 1)
                .help(L10n.f("恢复为首次打开应用时的间距（%1$d pt）", model.initialSpacing))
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

                Spacer(minLength: 0)
            }
        }
    }

    private var autoApplyRow: some View {
        HStack(alignment: .top, spacing: 9) {
            Button {
                model.toggleAutoApply(!model.autoApply)
            } label: {
                PillToggle(isOn: model.autoApply, width: 38, height: 22)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("auto-apply-toggle")
            .accessibilityLabel("自动应用".localized)
            .accessibilityValue(model.autoApply ? "已开启".localized : "已关闭".localized)
            .padding(.top, 1)

            VStack(alignment: .leading, spacing: 2) {
                Text("自动应用".localized)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(model.autoApply ? "松开滑块后自动让菜单栏生效".localized : "手动点击「立即应用」后生效".localized)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }

    // MARK: Participants

    private var participants: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("随间距重启的应用".localized)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                Text("点击可排除，避免重启某个应用".localized)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(2)
            }

            if model.spacingParticipantCandidates.isEmpty {
                Text("未检测到正在运行的第三方菜单栏应用。".localized)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textTertiary)
            } else {
                FlowLayout(spacing: 7) {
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

    private var footnote: some View {
        HStack(alignment: .top, spacing: 6) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 1)
            Text("间距仅作用于第三方应用图标；系统图标由 macOS 管理。图标很多、间距过大时，菜单栏可能出现「≪」折叠。".localized)
                .font(.system(size: 10))
                .foregroundStyle(Theme.textTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 2)
    }

    // MARK: State

    private var isAtInitial: Bool {
        Int(model.spacing.rounded()) == model.initialSpacing
    }

    private var statusTitle: String {
        switch model.spacingPhase {
        case .applying: return "正在应用新间距".localized
        case .applied: return "间距已就绪".localized
        case .failed: return "部分应用未生效".localized
        case .idle: return model.pendingSpacingChange ? "有未应用的更改".localized : "间距已就绪".localized
        }
    }

    private var statusColor: Color {
        switch model.spacingPhase {
        case .applying: return Theme.accentA
        case .failed: return Theme.amber
        case .applied: return Theme.green
        case .idle: return model.pendingSpacingChange ? Theme.accentA : Theme.green
        }
    }

    @ViewBuilder
    private var statusIcon: some View {
        ZStack {
            Circle()
                .fill(statusColor.opacity(0.15))
                .frame(width: 28, height: 28)
            switch model.spacingPhase {
            case .applying:
                ProgressView()
                    .controlSize(.mini)
                    .scaleEffect(0.75)
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.amber)
            case .applied:
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.green)
            case .idle:
                Image(systemName: model.pendingSpacingChange ? "clock.fill" : "checkmark.circle.fill")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(model.pendingSpacingChange ? Theme.accentA : Theme.green)
            }
        }
        .frame(width: 28, height: 28)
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
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(included ? Theme.textPrimary : Theme.textTertiary)
                    .lineLimit(1)
                if app.iconCount > 1 {
                    Text("×\(app.iconCount)")
                        .font(.system(size: 9.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(included ? Theme.accentA.opacity(0.95) : Theme.textTertiary)
                        .help(L10n.f("该应用当前发布了 %1$d 个菜单栏图标，会一起重启", app.iconCount))
                }
                Image(systemName: included ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(included ? Theme.accentA : Theme.textTertiary)
            }
            .padding(.horizontal, 8)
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
