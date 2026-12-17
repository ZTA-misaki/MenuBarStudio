import SwiftUI

/// Shown on the spacing and hide pages until Accessibility is granted.
///
/// Kept deliberately short and scannable: a one-line purpose, three steps,
/// the two actions, and a disclosure for the full explanation. macOS 27.3
/// no longer shows the old authorization alert and does not add the app to the
/// permission list by itself: the user adds the app under System Settings →
/// Privacy & Security → System & App Protection Override and chooses
/// "Override System Protections". The card therefore opens that pane directly.
struct AccessibilityPermissionCard: View {
    @EnvironmentObject var model: AppModel
    private var _showDetails = State<Bool>(wrappedValue: false)
    private var showDetails: Bool {
        get { _showDetails.wrappedValue }
        nonmutating set { _showDetails.wrappedValue = newValue }
    }

    var body: some View {
        GlassCard(padding: 14, tint: Theme.amber) {
            VStack(alignment: .leading, spacing: 9) {
                HStack(alignment: .top, spacing: 10) {
                    IconBadge(symbol: "hand.raised.fill", tint: Theme.amber, size: 32)
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 7) {
                            Text("开启辅助功能，识别菜单栏应用".localized)
                                .font(.system(size: 13.5, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("推荐".localized)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(Theme.amber)
                                .padding(.horizontal, 6)
                                .frame(height: 17)
                                .background(Capsule().fill(Theme.amber.opacity(0.14)))
                        }
                        Text("只读识别，按应用分组统计；数据只在本机处理。".localized)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "info.circle.fill")
                            .font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(Theme.amber)
                        Text("macOS 27.3 起需手动授权（约 1 分钟，只需一次）".localized)
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                    step(1, "点「打开授权设置…」→ 在「隐私与安全性 → 系统与 App 保护覆盖」点「+」。".localized)
                    step(2, "选「菜单栏工坊」（没有就点「选择 App…」）→ 点「覆盖系统保护」（不是「选择 Apps」）→ 按提示确认警告、输入密码并点「修改设置」。".localized)
                    step(3, "回到本窗口，约 1–2 秒自动识别。".localized)
                }
                .padding(9)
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
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("permission-why")
                    .accessibilityLabel("为什么需要辅助功能？".localized)

                    if showDetails {
                        Text("不同 Mac 上的后台程序和菜单栏图标各不相同，同一个应用还可能创建多个图标。授权后，本应用只读每个应用公开的菜单栏项目（AXExtrasMenuBar），据此按应用归组、统计图标数量，并在调节间距时重启真正拥有图标的第三方应用；隐藏时还能发现不在 Applications 文件夹、会被 macOS 强制隐藏的应用。\n扫描只在本机进行：不读取窗口内容与按键，不保存项目名称，不联网。未授权时仅按运行状态推测应用，列表可能不完整。".localized)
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
