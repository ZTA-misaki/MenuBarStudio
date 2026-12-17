import SwiftUI
import AppKit

/// Compact about/status card that sits under icon spacing in the left column
/// of the single-page dashboard.  Version, OS, permission, current spacing and
/// hiding state at a glance; the long-form "how it works" text now lives in
/// the README and on GitHub instead of filling a separate page.
struct AboutSection: View {
    @EnvironmentObject var model: AppModel

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.4.0"
    }

    private var osVersion: String {
        "macOS \(model.compatibility.versionString)"
    }

    private var hideStateValue: String {
        if model.isVisibilityBlocked { return "暂未生效".localized }
        if model.isHidingActive { return L10n.f("已隐藏 %1$d 项", model.hiddenCount) }
        if model.isLegacyHidingActive { return "分隔条隐藏中".localized }
        return "全部可见".localized
    }

    private var hideStateDot: Color {
        if model.isVisibilityBlocked { return Theme.amber }
        if model.isHidingActive || model.isLegacyHidingActive { return Theme.accentB }
        return Theme.green
    }

    private let columns = [
        GridItem(.flexible(), spacing: 12, alignment: .leading),
        GridItem(.flexible(), spacing: 12, alignment: .leading),
    ]

    var body: some View {
        GlassCard(padding: 16) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    BrandMark(size: 32)
                        .shadow(color: Theme.accentA.opacity(0.35), radius: 8, x: 0, y: 4)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("菜单栏工坊".localized)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Text(L10n.f("MenuBar Studio · 版本 %1$@", version))
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    Spacer(minLength: 4)
                    Link(destination: URL(string: "https://github.com/ZTA-misaki/MenuBarStudio")!) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left.forwardslash.chevron.right")
                                .font(.system(size: 9, weight: .bold))
                            Text("GitHub")
                                .font(.system(size: 10.5, weight: .semibold))
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .foregroundStyle(Theme.accentA)
                        .padding(.horizontal, 9)
                        .frame(height: 26)
                        .background(Capsule().fill(Theme.accentA.opacity(0.12)))
                        .overlay(Capsule().strokeBorder(Theme.accentA.opacity(0.26), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .help("GitHub 仓库")
                }

                Text("只读辅助功能 · 无网络、无遥测、无账号 · 开源 MIT".localized)
                    .font(.system(size: 10.5))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Rectangle().fill(Color.white.opacity(0.065)).frame(height: 1)

                LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                    statusItem(title: "系统版本".localized, value: osVersion, dot: nil)
                    statusItem(
                        title: "辅助功能".localized,
                        value: model.accessibilityTrusted ? (model.inventoryScanning ? "扫描中…".localized : "已授权".localized) : "未授权".localized,
                        dot: model.accessibilityTrusted ? Theme.green : Theme.amber
                    )
                    statusItem(title: "当前间距".localized, value: "\(Int(model.spacing)) pt", dot: nil)
                    statusItem(title: "隐藏状态".localized, value: hideStateValue, dot: hideStateDot)
                }

                HStack(spacing: 6) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Theme.textTertiary)
                    Text("隐藏仅在本应用运行时生效，退出即恢复；间距设置由系统记住。".localized)
                        .font(.system(size: 9.5))
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func statusItem(title: String, value: String, dot: Color?) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.system(size: 9.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
            HStack(spacing: 5) {
                if let dot = dot {
                    Circle().fill(dot).frame(width: 5.5, height: 5.5)
                }
                Text(value)
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
