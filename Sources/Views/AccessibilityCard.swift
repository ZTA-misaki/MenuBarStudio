import SwiftUI

/// Shown on the spacing and hide pages until Accessibility is granted.
///
/// Every macOS menu bar manager needs this permission to enumerate *other*
/// apps' status items; without it an app can only guess from bundle metadata.
/// The card explains exactly what is read and offers the system prompt plus a
/// direct link to System Settings.
struct AccessibilityPermissionCard: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        GlassCard(padding: 15, tint: Theme.amber) {
            VStack(alignment: .leading, spacing: 11) {
                HStack(alignment: .top, spacing: 11) {
                    IconBadge(symbol: "hand.raised.fill", tint: Theme.amber, size: 34)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 7) {
                            Text("开启「辅助功能」权限，自动识别这台 Mac 上的全部菜单栏应用")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("推荐")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(Theme.amber)
                                .padding(.horizontal, 6)
                                .frame(height: 17)
                                .background(Capsule().fill(Theme.amber.opacity(0.14)))
                        }
                        Text("不同 Mac 上的后台程序和菜单栏图标各不相同，同一个应用还可能创建多个图标。授权后，本应用只读每个应用公开的菜单栏项目（AXExtrasMenuBar），据此按应用归组、统计图标数量，并在调节间距时重启真正拥有图标的第三方应用；隐藏时还能发现不在 Applications 文件夹、会被 macOS 强制隐藏的应用。\n扫描只在本机进行：不读取窗口内容与按键，不保存项目名称，不联网。未授权时仅按运行状态推测应用，列表可能不完整。macOS 27.3 的系统设置把权限列表页显示为「系统与 App 保护覆盖」（位于「隐私与安全性」下），点下方按钮可直接打开。")
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textSecondary)
                            .lineSpacing(2.5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                HStack(spacing: 8) {
                    Button("授权辅助功能…") {
                        model.requestAccessibility()
                    }
                    .buttonStyle(AccentButtonStyle())
                    .accessibilityIdentifier("grant-accessibility")

                    Button("重新检查") {
                        model.checkAccessibilityStatus()
                    }
                    .buttonStyle(SoftButtonStyle())
                    .accessibilityIdentifier("recheck-accessibility")

                    Button("打开系统设置") {
                        model.openAccessibilitySettings()
                    }
                    .buttonStyle(SoftButtonStyle())
                    .accessibilityIdentifier("open-accessibility-settings")

                    Spacer(minLength: 0)
                }
            }
        }
        .accessibilityIdentifier("accessibility-card")
    }
}
