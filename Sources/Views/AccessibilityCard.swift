import SwiftUI

/// Compact permission banner at the top of the single-page dashboard.
///
/// The header row carries the purpose, the steps toggle and both actions; the
/// three-step guide is collapsed by default so spacing/hiding remain in view.
/// The header and steps follow the running macOS version:
/// * macOS 14–26 → Privacy & Security → Accessibility (system prompt works).
/// * macOS 27.0–27.2 → Device Control and Data Access (system prompt works).
/// * macOS 27.3+ → System & App Protection Override (manual add, no prompt).
struct AccessibilityPermissionCard: View {
    @EnvironmentObject var model: AppModel
    private var _showSteps = State<Bool>(wrappedValue: false)
    private var showSteps: Bool {
        get { _showSteps.wrappedValue }
        nonmutating set { _showSteps.wrappedValue = newValue }
    }
    private var _showDetails = State<Bool>(wrappedValue: false)
    private var showDetails: Bool {
        get { _showDetails.wrappedValue }
        nonmutating set { _showDetails.wrappedValue = newValue }
    }

    private var flow: PermissionFlow { model.compatibility.permissionFlow }

    /// The heading inside the step box; names the pane the user will see.
    private var flowHeaderKey: String {
        switch flow {
        case .overrideProtection:
            return "macOS 27.3 起需手动授权（约 1 分钟，只需一次）"
        case .deviceControlDataAccess:
            return "macOS 27 需在「设备控制与数据访问」中授权（约 1 分钟，只需一次）"
        case .accessibility:
            return "在「辅助功能」中授权（约 1 分钟，只需一次）"
        }
    }

    /// Three steps for the current OS. The override flow keeps the original
    /// macOS 27.3 wording; older systems use the system prompt + their pane.
    private var stepKeys: [String] {
        switch flow {
        case .overrideProtection:
            return [
                "点「打开授权设置…」→ 在「隐私与安全性 → 系统与 App 保护覆盖」点「+」。",
                "选「菜单栏工坊」（没有就点「选择 App…」）→ 点「覆盖系统保护」（不是「选择 Apps」）→ 按提示确认警告、输入密码并点「修改设置」。",
                "回到本窗口，约 1–2 秒自动识别。",
            ]
        case .deviceControlDataAccess:
            return [
                "点「打开授权设置…」；若出现系统授权提示，请点「打开系统设置」。",
                "在「隐私与安全性 → 设备控制与数据访问」中打开「菜单栏工坊」的开关；若未列出，点「+」添加 Applications 里的「菜单栏工坊」。",
                "回到本窗口，约 1–2 秒自动识别；若仍未生效，请退出并重新打开本应用。",
            ]
        case .accessibility:
            return [
                "点「打开授权设置…」；若出现系统授权提示，请点「打开系统设置」。",
                "在「隐私与安全性 → 辅助功能」中打开「菜单栏工坊」的开关；若未列出，点「+」添加 Applications 里的「菜单栏工坊」。",
                "回到本窗口，约 1–2 秒自动识别；若仍未生效，请退出并重新打开本应用。",
            ]
        }
    }

    /// The long disclosure: version-neutral on older systems (hiding is not
    /// available there), original macOS 27 wording on 27+.
    private var showDetailsKey: String {
        if flow == .overrideProtection || model.visibilityAvailable {
            return "不同 Mac 上的后台程序和菜单栏图标各不相同，同一个应用还可能创建多个图标。授权后，本应用只读每个应用公开的菜单栏项目（AXExtrasMenuBar），据此按应用归组、统计图标数量，并在调节间距时重启真正拥有图标的第三方应用；隐藏时还能发现不在 Applications 文件夹、会被 macOS 强制隐藏的应用。\n扫描只在本机进行：不读取窗口内容与按键，不保存项目名称，不联网。未授权时仅按运行状态推测应用，列表可能不完整。"
        }
        return "不同 Mac 上的后台程序和菜单栏图标各不相同，同一个应用还可能创建多个图标。授权后，本应用只读每个应用公开的菜单栏项目（AXExtrasMenuBar），据此按应用归组、统计图标数量，并在调节间距时重启真正拥有图标的第三方应用。\n扫描只在本机进行：不读取窗口内容与按键，不保存项目名称，不联网。未授权时仅按运行状态推测应用，列表可能不完整。"
    }

    var body: some View {
        GlassCard(padding: 12, tint: Theme.amber) {
            VStack(alignment: .leading, spacing: 9) {
                // Compact header: purpose + steps toggle + actions.
                HStack(alignment: .center, spacing: 10) {
                    IconBadge(symbol: "hand.raised.fill", tint: Theme.amber, size: 30)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 7) {
                            Text("开启辅助功能，识别菜单栏应用".localized)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("推荐".localized)
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Theme.amber)
                                .padding(.horizontal, 6)
                                .frame(height: 17)
                                .background(Capsule().fill(Theme.amber.opacity(0.14)))
                        }
                        Text("只读识别，按应用分组统计；数据只在本机处理。".localized)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.textSecondary)
                        Text(model.t(flowHeaderKey))
                            .font(.system(size: 9.5, weight: .semibold))
                            .foregroundStyle(Theme.amber.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                    }
                    Spacer(minLength: 8)

                    Button("打开授权设置…".localized) {
                        model.beginAccessibilityGrantFlow()
                    }
                    .buttonStyle(AccentButtonStyle())
                    .accessibilityIdentifier("grant-accessibility")

                    Button("重新检查".localized) {
                        model.recheckAccessibility()
                        withAnimation(.easeOut(duration: 0.16)) { showSteps = true }
                    }
                    .buttonStyle(SoftButtonStyle())
                    .accessibilityIdentifier("recheck-accessibility")

                    Button {
                        withAnimation(.easeOut(duration: 0.16)) { showSteps.toggle() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "list.number")
                                .font(.system(size: 9.5, weight: .semibold))
                            Text((showSteps ? "收起授权步骤" : "查看授权步骤").localized)
                            Image(systemName: showSteps ? "chevron.up" : "chevron.down")
                                .font(.system(size: 8, weight: .bold))
                        }
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .padding(.horizontal, 9)
                        .frame(height: 30)
                        .background(Capsule().fill(Color.white.opacity(0.055)))
                        .overlay(Capsule().strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
                        .contentShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("permission-steps-toggle")
                    .accessibilityLabel((showSteps ? "收起授权步骤" : "查看授权步骤").localized)
                }

                if showSteps {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(model.tf("已按 macOS %1$@ 自动匹配授权指引。", model.compatibility.versionString))
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Theme.textTertiary)
                            .padding(.bottom, 1)
                        ForEach(Array(stepKeys.enumerated()), id: \.offset) { index, key in
                            step(index + 1, model.t(key))
                        }
                        Text("macOS 更新后若找不到对应选项，请在「隐私与安全性」中查找相关的辅助功能或应用控制权限项。".localized)
                            .font(.system(size: 10))
                            .foregroundStyle(Theme.textTertiary)
                            .lineSpacing(1.8)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.top, 2)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white.opacity(0.035)))
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
                    .transition(.opacity)
                }

                if model.inventoryScanning {
                    HStack(spacing: 6) {
                        ProgressView()
                            .controlSize(.mini)
                            .scaleEffect(0.72)
                        Text("正在扫描菜单栏…".localized)
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.textTertiary)
                    }
                }

                if model.hasAccessibilityFeedback {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Theme.amber)
                            .padding(.top, 2)
                        Text(model.accessibilityFeedbackText)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.amber.opacity(0.95))
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 2)
                    .accessibilityIdentifier("accessibility-feedback")
                }

                VStack(alignment: .leading, spacing: 7) {
                    Button {
                        withAnimation(.easeOut(duration: 0.16)) { showDetails.toggle() }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "questionmark.circle")
                            Text("为什么需要辅助功能？".localized)
                            Image(systemName: showDetails ? "chevron.up" : "chevron.down")
                                .font(.system(size: 8.5, weight: .bold))
                        }
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("permission-why")
                    .accessibilityLabel("为什么需要辅助功能？".localized)

                    if showDetails {
                        Text(model.t(showDetailsKey))
                            .font(.system(size: 10.5))
                            .foregroundStyle(Theme.textTertiary)
                            .lineSpacing(2.2)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 2)
                            .transition(.opacity)
                    }
                }
            }
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text("\(number).")
                .font(.system(size: 11, weight: .semibold, design: .rounded))
                .foregroundStyle(Theme.amber)
                .frame(width: 14, alignment: .leading)
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textSecondary)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
