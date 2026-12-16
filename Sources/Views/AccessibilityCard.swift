import SwiftUI

/// Shown on the spacing and hide pages until Accessibility is granted.
///
/// Every macOS menu bar manager needs this permission to enumerate *other*
/// apps' status items. Since macOS 27.3 the system no longer shows the old
/// "Open System Settings / Deny" alert and no longer adds the app to the
/// permission list by itself: the user adds the app under System Settings →
/// Privacy & Security → System & App Protection Override and chooses
/// "Override System Protections". The card therefore opens that pane directly
/// and shows the exact steps, including the "don't choose Choose Apps" trap.
struct AccessibilityPermissionCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        GlassCard(padding: 15, tint: Theme.amber) {
            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .top, spacing: 11) {
                    IconBadge(symbol: "hand.raised.fill", tint: Theme.amber, size: 34)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 7) {
                            Text("开启「辅助功能」，自动识别这台 Mac 上的全部菜单栏应用".localized)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("推荐".localized)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(Theme.amber)
                                .padding(.horizontal, 6)
                                .frame(height: 17)
                                .background(Capsule().fill(Theme.amber.opacity(0.14)))
                        }
                        Text("不同 Mac 上的后台程序和菜单栏图标各不相同，同一个应用还可能创建多个图标。授权后，本应用只读每个应用公开的菜单栏项目（AXExtrasMenuBar），据此按应用归组、统计图标数量，并在调节间距时重启真正拥有图标的第三方应用；隐藏时还能发现不在 Applications 文件夹、会被 macOS 强制隐藏的应用。\n扫描只在本机进行：不读取窗口内容与按键，不保存项目名称，不联网。未授权时仅按运行状态推测应用，列表可能不完整。".localized)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textSecondary)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                VStack(alignment: .leading, spacing: 5) {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Theme.amber)
                        Text("macOS 27.3 起系统不再弹出授权提示，需要手动添加（约 1 分钟，只需一次）：".localized)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    step(1, "点下方「打开授权设置…」；在「隐私与安全性 → 系统与 App 保护覆盖」中点击列表左下的「+」。".localized)
                    step(2, "在「最近请求」中选「菜单栏工坊」；若没有，点「选择 App…」，从「应用程序」中选择「菜单栏工坊」。".localized)
                    step(3, "在弹窗中点击「覆盖系统保护」（Override System Protections）——不要点「选择 Apps」；依次确认 5 个警告（需向下滚动）→「允许系统与 App 保护覆盖」→ 输入 Mac 密码 →「修改设置」。".localized)
                    step(4, "回到本窗口：约 1–2 秒自动识别，无需重启。".localized)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white.opacity(0.035)))
                .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 1))

                HStack(spacing: 8) {
                    Button("打开授权设置…".localized) {
                        model.beginAccessibilityGrantFlow()
                    }
                    .buttonStyle(AccentButtonStyle())
                    .accessibilityIdentifier("grant-accessibility")

                    Button("重新检查".localized) {
                        model.recheckAccessibility()
                    }
                    .buttonStyle(SoftButtonStyle())
                    .accessibilityIdentifier("recheck-accessibility")

                    Spacer(minLength: 0)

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
            }
        }
        .accessibilityIdentifier("accessibility-card")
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
