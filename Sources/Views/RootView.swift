import SwiftUI
import AppKit

/// The whole app on one page.  No sidebar, no page switching: spacing,
/// hiding, permissions and the about/status summary live in a single
/// dashboard.  The language switcher and quit action stay pinned in the
/// header, the main area scrolls as one document.
struct RootView: View {
    @EnvironmentObject var model: AppModel
    private var _showPicker = State<Bool>(wrappedValue: false)
    private var showPicker: Bool {
        get { _showPicker.wrappedValue }
        nonmutating set { _showPicker.wrappedValue = newValue }
    }

    private var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.4.0"
    }

    var body: some View {
        ZStack {
            AppBackground()

            VStack(spacing: 0) {
                topBar

                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if !model.accessibilityTrusted {
                            AccessibilityPermissionCard()
                        }

                        HStack(alignment: .top, spacing: 16) {
                            VStack(spacing: 16) {
                                SpacingSection()
                                AboutSection()
                            }
                            .frame(width: 350)

                            HideSection(onAddApp: {
                                model.refreshCandidates()
                                showPicker = true
                            })
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding(.horizontal, 28)
                    .padding(.top, 16)
                    .padding(.bottom, 30)
                    .frame(maxWidth: 1200, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .id(model.language)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            if showPicker {
                Color.black.opacity(0.58)
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { showPicker = false }
                    .transition(.opacity)
                    .zIndex(1)

                AppPickerSheet(onClose: { showPicker = false })
                    .environmentObject(model)
                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    .zIndex(2)
            }
        }
        .frame(minWidth: 940, minHeight: 660)
        .preferredColorScheme(.dark)
        .animation(.easeOut(duration: 0.16), value: showPicker)
    }

    // MARK: Header

    private var topBar: some View {
        HStack(spacing: 12) {
            BrandMark(size: 38)
                .shadow(color: Theme.accentA.opacity(0.45), radius: 11, x: 0, y: 5)

            VStack(alignment: .leading, spacing: 1) {
                Text("菜单栏工坊".localized)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                Text("MenuBar Studio · \(version)")
                    .font(.system(size: 10, weight: .medium))
                    .tracking(0.3)
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
            }

            Spacer(minLength: 12)

            headerStatus
            LanguageSwitcher()

            Button {
                NSApp.terminate(nil)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "power")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("退出应用".localized)
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundStyle(Theme.textSecondary)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Capsule().fill(Color.white.opacity(0.045)))
                .overlay(Capsule().strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("quit-app")
            .help("退出后自动恢复所有被隐藏的图标".localized)
        }
        .padding(.horizontal, 28)
        .frame(maxWidth: 1200)
        .frame(height: 64)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.16))
        .overlay(alignment: .bottom) {
            Rectangle().fill(Color.white.opacity(0.06)).frame(height: 1)
        }
    }

    @ViewBuilder
    private var headerStatus: some View {
        if model.isVisibilityBlocked {
            PillLabel(text: L10n.f("%1$d 项待生效", model.hiddenCount), symbol: "exclamationmark.triangle.fill", color: Theme.amber)
        } else if model.isHidingActive {
            PillLabel(text: L10n.f("已隐藏 %1$d 项", model.hiddenCount), symbol: "eye.slash.fill", color: Theme.accentB)
        } else if model.visibilityAvailable {
            PillLabel(text: "全部可见".localized, symbol: "eye.fill", color: Theme.textSecondary)
        } else {
            PillLabel(text: L10n.f("兼容模式 · macOS %1$@", model.compatibility.versionString), symbol: "exclamationmark.triangle.fill", color: Theme.amber)
        }
    }
}
