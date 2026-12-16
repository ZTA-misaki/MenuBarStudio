import SwiftUI

/// The single language-settings area of the app: a prominent segmented
/// switcher pinned to the top-right of every page.
///
/// All five languages are visible at once, with the active one highlighted in
/// the accent gradient. One click switches the whole interface (window,
/// sidebar, pages, menus and dynamic status messages) immediately and saves
/// the choice. It is deliberately the only place language is configured —
/// there is no language entry in the left sidebar and no separate settings
/// page or menu item.
struct LanguageSwitcher: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        HStack(spacing: 4) {
            HStack(spacing: 5) {
                Image(systemName: "globe")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Theme.accentA)
                Text("语言设置".localized)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize()
            }
            .padding(.trailing, 3)

            ForEach(AppLanguage.allCases) { language in
                let selected = language == model.language
                Button {
                    if !selected { model.setLanguage(language) }
                } label: {
                    Text(language.nativeName)
                        .font(.system(size: 11.5, weight: selected ? .bold : .medium))
                        .foregroundStyle(selected ? Color.white : Theme.textSecondary)
                        .padding(.horizontal, 9)
                        .frame(height: 27)
                        .background(
                            Capsule().fill(
                                selected
                                    ? AnyShapeStyle(LinearGradient(
                                        colors: [Theme.accentA, Theme.accentB],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ))
                                    : AnyShapeStyle(Color.white.opacity(0.05))
                            )
                        )
                        .overlay(
                            Capsule().strokeBorder(
                                selected ? Color.white.opacity(0.32) : Color.white.opacity(0.08),
                                lineWidth: 1
                            )
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("language-quick-\(language.rawValue)")
                .accessibilityLabel(language.nativeName)
                .accessibilityAddTraits(selected ? [.isSelected] : [])
                .help("切换界面语言".localized)
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(Capsule().fill(Color.black.opacity(0.24)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
        .shadow(color: Color.black.opacity(0.20), radius: 12, x: 0, y: 5)
        .fixedSize()
        .accessibilityElement(children: .contain)
        .accessibilityLabel("语言设置".localized)
    }
}
