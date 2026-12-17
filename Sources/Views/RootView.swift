import SwiftUI
import AppKit

enum AppTab: String, CaseIterable, Identifiable {
    case spacing
    case hide
    case about

    var id: String { rawValue }
}

struct RootView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        ZStack {
            AppBackground()

            HStack(spacing: 0) {
                sidebar
                Rectangle()
                    .fill(Color.white.opacity(0.065))
                    .frame(width: 1)
                    .ignoresSafeArea()
                VStack(spacing: 0) {
                    topBar
                    content
                        .id(model.language)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .frame(minWidth: 940, minHeight: 660)
        .preferredColorScheme(.dark)
    }

    /// Persistent language switcher: stays pinned above every page, including
    /// the language settings page, so switching is always one click away.
    private var topBar: some View {
        HStack(spacing: 10) {
            Spacer(minLength: 0)
            LanguageSwitcher()
        }
        .padding(.horizontal, 24)
        .padding(.top, 16)
    }

    // MARK: Sidebar

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 11) {
                BrandMark(size: 42)
                    .shadow(color: Theme.accentA.opacity(0.45), radius: 12, x: 0, y: 5)
                VStack(alignment: .leading, spacing: 1) {
                    Text("菜单栏工坊".localized)
                        .font(.system(size: 16.5, weight: .bold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.70)
                    Text("MenuBar Studio")
                        .font(.system(size: 10, weight: .medium))
                        .tracking(0.5)
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            .padding(.top, 46)
            .padding(.horizontal, 20)
            .padding(.bottom, 24)

            Text("管理".localized)
                .font(.system(size: 10, weight: .semibold))
                .tracking(1.4)
                .foregroundStyle(Theme.textTertiary)
                .padding(.horizontal, 24)
                .padding(.bottom, 8)

            VStack(spacing: 6) {
                SidebarItem(
                    title: "图标间距".localized,
                    symbol: "arrow.left.and.right",
                    isSelected: model.currentTab == .spacing,
                    badge: "\(Int(model.spacing)) pt",
                    identifier: "nav-spacing"
                ) { model.currentTab = .spacing }

                SidebarItem(
                    title: "隐藏图标".localized,
                    symbol: "eye.slash.fill",
                    isSelected: model.currentTab == .hide,
                    badge: model.visibilityAvailable
                        ? (model.hiddenCount > 0 ? "\(model.hiddenCount)" : nil)
                        : (model.isLegacyHidingActive ? "ON" : nil),
                    identifier: "nav-hide"
                ) { model.currentTab = .hide }

            }
            .padding(.horizontal, 12)

            Spacer(minLength: 16)

            statusCard
                .padding(.horizontal, 14)
                .padding(.bottom, 12)

            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1)
                .padding(.horizontal, 18)

            VStack(spacing: 2) {
                SidebarItem(
                    title: "关于".localized,
                    symbol: "info.circle.fill",
                    isSelected: model.currentTab == .about,
                    identifier: "nav-about"
                ) { model.currentTab = .about }

                Button {
                    NSApp.terminate(nil)
                } label: {
                    HStack(spacing: 11) {
                        Image(systemName: "power")
                            .font(.system(size: 13, weight: .semibold))
                            .frame(width: 20)
                        Text("退出应用".localized)
                            .font(.system(size: 13, weight: .medium))
                        Spacer(minLength: 0)
                    }
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("quit-app")
                .help("退出后自动恢复所有被隐藏的图标".localized)
            }
            .padding(.horizontal, 12)
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .frame(width: 224)
        .background(Color.white.opacity(0.018))
    }

    private var statusCard: some View {
        let nativeActive = model.isHidingActive
        let legacyActive = model.isLegacyHidingActive
        let anyActive = nativeActive || legacyActive
        let blocked = model.isVisibilityBlocked
        let title: String = {
            if blocked { return "隐藏未生效".localized }
            if anyActive { return "隐藏生效中".localized }
            if model.visibilityAvailable { return "全部图标可见".localized }
            return "兼容模式".localized
        }()
        let message: String = {
            if blocked { return "部分项目暂不能安全隐藏；请到「隐藏图标」页查看原因，处理后会重试。".localized }
            if anyActive { return "退出应用会自动恢复全部图标与系统行为。".localized }
            if model.visibilityAvailable { return "在「隐藏图标」中挑选不想看到的菜单栏项目。".localized }
            if model.isLegacyHidingAvailable { return "可在「隐藏图标」页试用实验性的分隔条隐藏（整段隐藏，非逐项）。".localized }
            return "隐藏图标需要 macOS 27；图标间距、应用识别与五种语言仍可使用。".localized
        }()
        let dotColor: Color = blocked
            ? Theme.amber
            : (anyActive ? Theme.green : (model.visibilityAvailable ? Color.white.opacity(0.32) : Theme.amber.opacity(0.8)))
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                StatusDot(color: dotColor, size: 6)
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer(minLength: 0)
                if nativeActive {
                    Text(model.isVisibilityBlocked ? L10n.f("%1$d 项待生效", model.hiddenCount) : L10n.f("%1$d 项", model.hiddenCount))
                        .font(.system(size: 10.5, weight: .semibold, design: .rounded))
                        .foregroundStyle(Theme.textSecondary)
                }
            }

            Text(message)
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textTertiary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            if anyActive {
                Button {
                    model.revealAll()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 10, weight: .semibold))
                        Text("全部恢复显示".localized)
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .foregroundStyle(Theme.textPrimary)
                    .frame(maxWidth: .infinity)
                    .frame(height: 28)
                    .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(Color.white.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("sidebar-reveal-all")
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            blocked ? Theme.amber.opacity(0.12) : (anyActive ? Theme.accentA.opacity(0.14) : Color.white.opacity(0.05)),
                            Color.white.opacity(0.025),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .strokeBorder(
                    blocked ? Theme.amber.opacity(0.30) : (anyActive ? Theme.accentA.opacity(0.28) : Color.white.opacity(0.08)),
                    lineWidth: 1
                )
        )
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        switch model.currentTab {
        case .spacing:
            SpacingPage()
        case .hide:
            HidePage()
        case .about:
            AboutPage()
        }
    }
}

struct SidebarItem: View {
    let title: String
    let symbol: String
    let isSelected: Bool
    var badge: String? = nil
    var identifier: String = ""
    let action: () -> Void

    private var _hovering = State<Bool>(wrappedValue: false)
    private var hovering: Bool {
        get { _hovering.wrappedValue }
        nonmutating set { _hovering.wrappedValue = newValue }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 20)
                    .foregroundStyle(isSelected ? Color.white : Theme.textSecondary)
                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                    .foregroundStyle(isSelected ? Color.white : Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.72)
                Spacer(minLength: 0)
                if let badge = badge {
                    Text(badge)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(isSelected ? Color.white.opacity(0.92) : Theme.textSecondary)
                        .padding(.horizontal, 7)
                        .frame(height: 19)
                        .background(
                            Capsule().fill(isSelected ? Color.white.opacity(0.16) : Color.white.opacity(0.07))
                        )
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(
                        isSelected
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [Theme.accentA.opacity(0.34), Theme.accentB.opacity(0.22)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            : AnyShapeStyle(hovering ? Color.white.opacity(0.055) : Color.clear)
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(isSelected ? Color.white.opacity(0.16) : Color.clear, lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { _hovering.wrappedValue = $0 }
        .accessibilityIdentifier(identifier)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}
