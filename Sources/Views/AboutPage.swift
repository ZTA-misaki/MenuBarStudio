import SwiftUI
import AppKit

struct AboutPage: View {
    @EnvironmentObject var model: AppModel

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var osVersion: String {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        return "macOS \(v.majorVersion).\(v.minorVersion)"
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                Text("关于".localized)
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)

                heroCard
                featureGrid
                howCard
                statusCard
                footer
            }
            .padding(.horizontal, 28)
            .padding(.top, 14)
            .padding(.bottom, 24)
            .frame(maxWidth: 860, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var heroCard: some View {
        GlassCard(padding: 22, tint: Theme.accentA) {
            HStack(spacing: 20) {
                BrandMark(size: 88)
                    .shadow(color: Theme.accentA.opacity(0.5), radius: 24, x: 0, y: 12)
                VStack(alignment: .leading, spacing: 4) {
                    Text("菜单栏工坊".localized)
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text(L10n.f("MenuBar Studio · 版本 %1$@", version))
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    Text("让菜单栏，井然有序。".localized)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.top, 3)
                    HStack(spacing: 6) {
                        PillLabel(text: "原生 SwiftUI".localized, symbol: "sparkles")
                        PillLabel(text: "辅助功能 · 只读识别".localized, symbol: "hand.raised.fill")
                        PillLabel(text: "完全本地运行".localized, symbol: "bolt.fill")
                    }
                    .padding(.top, 6)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private var featureGrid: some View {
        HStack(alignment: .top, spacing: 10) {
            FeatureCard(
                symbol: "arrow.left.and.right",
                tint: Theme.accentA,
                title: "实时间距预览".localized,
                detail: "拖动滑块时预览与数值即时变化，松开后自动让真实的菜单栏采用新间距。".localized
            )
            FeatureCard(
                symbol: "eye.slash.fill",
                tint: Theme.accentB,
                title: "系统图标也能隐藏".localized,
                detail: "Wi‑Fi、电池、时钟、控制中心，以及自动识别出的第三方应用图标，都可以一键隐藏；同一应用的多个图标一起隐藏。".localized
            )
            FeatureCard(
                symbol: "arrow.counterclockwise",
                tint: Theme.accentC,
                title: "随时可逆".localized,
                detail: "退出应用即恢复全部图标与系统行为；间距设置会被系统记住，下次登录仍然有效。".localized
            )
        }
    }

    private var howCard: some View {
        GlassCard(padding: 18) {
            VStack(alignment: .leading, spacing: 13) {
                Text("工作原理".localized)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)

                InfoRow(
                    symbol: "arrow.left.and.right",
                    title: "图标间距".localized,
                    detail: "通过辅助功能读取每个应用公开的菜单栏项目，识别这台 Mac 上真正拥有图标的第三方应用（一个应用可以有多个图标）；写入 NSStatusItemSpacing 与 NSStatusItemSelectionPadding 后，只重启这些应用让它们采用新间距。macOS 27 中系统自带图标的间距由系统固定，天气与输入法菜单由系统托管、不参与自动重启。".localized,
                    tint: Theme.accentA
                )
                InfoRow(
                    symbol: "eye.slash.fill",
                    title: "隐藏图标".localized,
                    detail: "使用 macOS 27 的菜单栏可见性限制（与评估模式相同的机制），只保留允许显示的图标。隐藏按应用生效，同一应用的多个图标会一起隐藏；退出本应用后限制自动解除。隐藏前会检查不在 Applications 文件夹的应用（macOS 会强制隐藏它们）与无法识别归属的图标，发现风险会先暂停并提示处理。".localized,
                    tint: Theme.accentB
                )
                InfoRow(
                    symbol: "lock.fill",
                    title: "权限与隐私".localized,
                    detail: "需要「辅助功能」权限来只读枚举各应用的菜单栏项目（AXExtrasMenuBar）——这是跨 Mac 自动识别应用与多图标应用的基础，与 Ice、Thaw 等菜单栏管理器的做法相同；不申请屏幕录制、输入监控等权限。macOS 27.3 起需在「隐私与安全性 → 系统与 App 保护覆盖」中手动添加本应用并选择「覆盖系统保护」（系统不再弹出授权提示）。扫描结果与设置只保存在本机，不联网、不上传任何数据。".localized,
                    tint: Theme.accentC
                )
            }
        }
    }

    private var statusCard: some View {
        GlassCard(padding: 16) {
            HStack(spacing: 0) {
                statusItem(title: "系统版本".localized, value: osVersion, dot: nil)
                statusDivider
                statusItem(
                    title: "隐藏接口".localized,
                    value: model.visibilityAvailable ? "可用".localized : "不可用".localized,
                    dot: model.visibilityAvailable ? Theme.green : Theme.amber
                )
                statusDivider
                statusItem(
                    title: "辅助功能".localized,
                    value: model.accessibilityTrusted ? (model.inventoryScanning ? "扫描中…".localized : "已授权".localized) : "未授权".localized,
                    dot: model.accessibilityTrusted ? Theme.green : Theme.amber
                )
                statusDivider
                statusItem(
                    title: "当前间距".localized,
                    value: "\(Int(model.spacing)) / \(Int(model.padding)) pt",
                    dot: nil
                )
                statusDivider
                statusItem(
                    title: "隐藏状态".localized,
                    value: model.isVisibilityBlocked ? "暂未生效".localized : (model.isHidingActive ? L10n.f("已隐藏 %1$d 项", model.hiddenCount) : "全部可见".localized),
                    dot: model.isVisibilityBlocked ? Theme.amber : (model.isHidingActive ? Theme.accentB : Theme.green)
                )
            }
        }
    }

    private func statusItem(title: String, value: String, dot: Color?) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
            HStack(spacing: 6) {
                if let dot = dot {
                    Circle().fill(dot).frame(width: 6, height: 6)
                }
                Text(value)
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 6)
    }

    private var statusDivider: some View {
        Rectangle()
            .fill(Color.white.opacity(0.08))
            .frame(width: 1, height: 30)
            .padding(.horizontal, 8)
    }

    private var footer: some View {
        HStack {
            Text("为 macOS 27 打造 · 所有数据仅保存在本机".localized)
                .font(.system(size: 10.5))
                .foregroundStyle(Theme.textTertiary)
            Spacer()
            Text("MenuBar Studio \(version)")
                .font(.system(size: 10.5, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
        }
        .padding(.horizontal, 4)
        .padding(.top, 2)
    }
}

struct FeatureCard: View {
    let symbol: String
    let tint: Color
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            IconBadge(symbol: symbol, tint: tint, size: 34)
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 162, alignment: .topLeading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color.white.opacity(0.065), Color.white.opacity(0.025)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.14), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }
}
