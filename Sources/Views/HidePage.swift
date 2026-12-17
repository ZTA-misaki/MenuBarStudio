import SwiftUI
import AppKit

struct HidePage: View {
    @EnvironmentObject var model: AppModel
    private var _showPicker = State<Bool>(wrappedValue: false)
    private var showPicker: Bool {
        get { _showPicker.wrappedValue }
        nonmutating set { _showPicker.wrappedValue = newValue }
    }

    private let threeColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 3)
    private let twoColumns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 2)

    var body: some View {
        ZStack {
            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if model.visibilityAvailable {
                        if !model.accessibilityTrusted {
                            AccessibilityPermissionCard()
                        }
                        statusBanner
                        if case .failed(let message) = model.visibilityPhase {
                            errorRow(message)
                        }
                        systemSection
                        extrasSection
                        appsSection
                        footerNote
                    } else {
                        unavailableCard
                        if model.isLegacyHidingAvailable {
                            legacyHideCard
                        }
                    }
                }
                .padding(.horizontal, 28)
                .padding(.top, 14)
                .padding(.bottom, 24)
                .frame(maxWidth: 860, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }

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
        .animation(.easeOut(duration: 0.16), value: showPicker)
    }

    // MARK: Header

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text("隐藏图标".localized)
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.textPrimary)
                Text(
                    model.visibilityAvailable
                        ? "点一下开关，让图标立即从菜单栏消失；再次点击即可恢复。".localized
                        : "当前系统不支持逐项隐藏；可在下方试用实验性的分隔条隐藏。".localized
                )
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer(minLength: 12)
            if !model.visibilityAvailable {
                PillLabel(text: "需 macOS 27".localized, symbol: "exclamationmark.triangle.fill", color: Theme.amber)
            } else if model.isVisibilityBlocked {
                PillLabel(text: L10n.f("%1$d 项待生效", model.hiddenCount), symbol: "exclamationmark.triangle.fill", color: Theme.amber)
            } else if model.isHidingActive {
                PillLabel(
                    text: L10n.f("已隐藏 %1$d 项", model.hiddenCount),
                    symbol: "eye.slash.fill",
                    color: Theme.accentB
                )
            } else {
                PillLabel(text: "全部可见".localized, symbol: "eye.fill", color: Theme.textSecondary)
            }
        }
    }

    // MARK: Compatibility (macOS 14–26)

    /// Replaces the toggles on systems without the macOS 27 visibility
    /// restriction. Hidden selections are preserved but never applied here.
    private var unavailableCard: some View {
        GlassCard(padding: 20, tint: Theme.amber) {
            HStack(alignment: .top, spacing: 14) {
                IconBadge(symbol: "eye.slash.fill", tint: Theme.amber, size: 38)
                VStack(alignment: .leading, spacing: 8) {
                    Text("隐藏图标需要 macOS 27".localized)
                        .font(.system(size: 16.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text(L10n.f("当前为 macOS %1$@。逐项隐藏依赖 macOS 27 的菜单栏可见性接口；在旧系统上，本应用仍可使用图标间距、辅助功能扫描与五种语言，并在下方提供实验性的分隔条隐藏。", model.compatibility.versionString))
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.textSecondary)
                        .lineSpacing(2.5)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("前往图标间距".localized) {
                        model.currentTab = .spacing
                    }
                    .buttonStyle(AccentButtonStyle())
                    .accessibilityIdentifier("go-to-spacing")
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("hide-unavailable-card")
    }

    // MARK: Experimental divider hiding (macOS 14–26, or fallback when the native framework is missing)

    /// Section-based hiding using an expanded ↕ separator status item. It is
    /// clearly labelled as experimental and non-per-item.
    private var legacyHideCard: some View {
        GlassCard(padding: 18, tint: Theme.accentA) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    IconBadge(symbol: "arrow.left.and.right", tint: Theme.accentA, size: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 7) {
                            Text("分隔条隐藏（实验性）".localized)
                                .font(.system(size: 14.5, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("实验性".localized)
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(Theme.accentA)
                                .padding(.horizontal, 6)
                                .frame(height: 17)
                                .background(Capsule().fill(Theme.accentA.opacity(0.14)))
                        }
                        Text("整段隐藏 · 非逐项 · 无需辅助功能权限".localized)
                            .font(.system(size: 11.5))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }

                Text("当前系统没有可用的原生逐项隐藏接口（macOS 14–26 没有该接口；未来系统更新后也可能暂时不可用）。这里用「分隔条」方式：本应用在菜单栏放一个 ↔ 分隔条；打开开关后，分隔条左侧的所有图标会被整体推出屏幕。\n1. 打开开关即可隐藏左侧图标。\n2. 调整范围：先关闭开关，按住 ⌘ 把菜单栏上的 ↔ 分隔条拖到目标位置，再重新打开。\n3. 关闭开关、点「全部恢复显示」或退出本应用即可恢复；退出应用时移除分隔条。\n无需辅助功能权限；但不能逐项选择，隐藏的是分隔条左侧的全部图标（包括位于左侧的系统图标），且为实验性功能，不同系统版本的表现可能不同。".localized)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(2.4)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    model.setLegacyDividerActive(!model.isLegacyHidingActive)
                } label: {
                    HStack(spacing: 9) {
                        Text((model.isLegacyHidingActive ? "恢复左侧图标" : "隐藏左侧图标").localized)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        PillToggle(isOn: model.isLegacyHidingActive, width: 36, height: 22)
                    }
                    .padding(.horizontal, 12)
                    .frame(height: 38)
                    .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white.opacity(0.06)))
                    .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("legacy-divider-toggle")

                if model.isLegacyHidingActive {
                    Text("生效中：分隔条左侧的图标已移出屏幕。关闭开关或退出应用即可恢复。".localized)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.accentA)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("legacy-divider-active-note")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityIdentifier("legacy-hide-card")
    }

    // MARK: Banner

    private var statusBanner: some View {
        let blocked = model.isVisibilityBlocked
        let active = model.isHidingActive && !blocked
        let requested = model.isHidingActive
        let accentA = blocked ? Theme.amber : Theme.accentA
        let accentB = blocked ? Theme.amber : Theme.accentB
        let icon = blocked ? "exclamationmark.triangle.fill" : (active ? "eye.slash.fill" : "eye.fill")
        let title = blocked
            ? L10n.f("隐藏暂未生效 · %1$d 项待处理", model.hiddenCount)
            : (active ? L10n.f("已隐藏 %1$d 个菜单栏项目", model.hiddenCount) : "所有图标都在菜单栏上".localized)
        let message: String = blocked
            ? "当前所有图标仍然可见。请先处理下方提示；处理完成后会自动重试隐藏。".localized
            : (active
                ? "隐藏已立即生效。退出「菜单栏工坊」会自动恢复全部图标与系统行为。".localized
                : "从下方选择想隐藏的系统图标或应用，点一下立即生效。".localized)
        return HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [accentA.opacity(requested ? 0.9 : 0.45), accentB.opacity(requested ? 0.85 : 0.38)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 42, height: 42)
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .shadow(color: accentA.opacity(requested ? 0.4 : 0.15), radius: 12, x: 0, y: 5)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(title)
                        .font(.system(size: 16.5, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    if model.visibilityPhase == .applying {
                        ProgressView()
                            .controlSize(.mini)
                            .scaleEffect(0.7)
                            .frame(width: 12, height: 12)
                    }
                }
                Text(message)
                .font(.system(size: 11.5))
                .foregroundStyle(Theme.textSecondary)
            }

            Spacer(minLength: 8)

            if model.isHidingActive {
                Button {
                    model.revealAll()
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 11, weight: .semibold))
                        Text("全部显示".localized)
                    }
                }
                .buttonStyle(SoftButtonStyle())
                .accessibilityIdentifier("reveal-all")
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                    colors: [
                            accentA.opacity(requested ? 0.26 : 0.10),
                            accentB.opacity(requested ? 0.14 : 0.04),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.17), Color.white.opacity(0.04)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
    }

    private func errorRow(_ message: String) -> some View {
        HStack(spacing: 7) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 11, weight: .semibold))
            Text(message)
                .font(.system(size: 11.5))
                .fixedSize(horizontal: false, vertical: true)
        }
        .foregroundStyle(Theme.amber)
        .padding(.horizontal, 4)
    }

    // MARK: Sections

    private var systemSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaption(title: "系统图标".localized, detail: "macOS 自带的菜单栏项目".localized)
            LazyVGrid(columns: threeColumns, spacing: 10) {
                ForEach(SystemItem.all) { item in
                    HideTile(
                        name: item.name.localized,
                        detail: item.detail.localized,
                        symbol: item.symbol,
                        tint: Color(hex: item.tintHex),
                        isHidden: model.isSystemHidden(item.id),
                        identifier: "hide-system-\(item.id)"
                    ) {
                        model.setSystemItem(item.id, hidden: !model.isSystemHidden(item.id))
                    }
                }
            }
        }
    }

    private var extrasSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaption(title: "更多系统组件".localized, detail: "按应用包隐藏，仅在其出现于菜单栏时可见".localized)
            LazyVGrid(columns: twoColumns, spacing: 10) {
                ForEach(SystemExtra.all) { extra in
                    HideTile(
                        name: extra.name.localized,
                        detail: extra.detail.localized,
                        symbol: extra.symbol,
                        tint: Color(hex: extra.tintHex),
                        isHidden: model.isSystemExtraHidden(extra.bundleID),
                        identifier: "hide-extra-\(extra.symbol)"
                    ) {
                        model.setSystemExtra(extra.bundleID, hidden: !model.isSystemExtraHidden(extra.bundleID))
                    }
                }
            }
        }
    }

    private var appsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionCaption(title: "应用".localized, detail: model.inventorySummaryText.map { L10n.f("%1$@ · 隐藏会作用于该应用的全部图标", $0) } ?? "隐藏会作用于该应用的全部菜单栏图标".localized)
            LazyVGrid(columns: twoColumns, spacing: 10) {
                ForEach(model.candidates) { app in
                    AppHideTile(
                        app: app,
                        isHidden: model.isAppHidden(app.bundleID)
                    ) {
                        model.setApp(app.bundleID, hidden: !model.isAppHidden(app.bundleID))
                    }
                }
                AddAppTile {
                    model.refreshCandidates()
                    showPicker = true
                }
            }
        }
    }

    private var footerNote: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "info.circle.fill")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .padding(.top, 1)
            VStack(alignment: .leading, spacing: 3) {
                Text("隐藏通过 macOS 27 的菜单栏可见性限制实现，仅在「菜单栏工坊」运行时生效；退出应用后会自动恢复所有图标。".localized)
                if model.visibilityAvailable {
                    Text("隐藏期间，系统时钟的「通知中心」点击与麦克风/相机指示可能受影响。同一应用的多个菜单栏图标会一起隐藏。\n授权辅助功能后，应用列表与图标数量来自实时识别；位于 Applications 之外的应用会被 macOS 在隐藏时强制隐藏，因此本应用会先暂停隐藏并提示你处理。".localized)
                }
            }
            .font(.system(size: 10.5))
            .foregroundStyle(Theme.textTertiary)
            .lineSpacing(2)
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white.opacity(0.028)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
        .padding(.top, 2)
    }
}

// MARK: - Tiles

struct HideTile: View {
    let name: String
    let detail: String
    let symbol: String
    let tint: Color
    let isHidden: Bool
    let identifier: String
    let action: () -> Void

    private var _hovering = State<Bool>(wrappedValue: false)
    private var hovering: Bool {
        get { _hovering.wrappedValue }
        nonmutating set { _hovering.wrappedValue = newValue }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 9) {
                ZStack(alignment: .bottomTrailing) {
                    IconBadge(symbol: symbol, tint: tint, size: 32, dimmed: isHidden)
                    if isHidden {
                        Image(systemName: "eye.slash.fill")
                            .font(.system(size: 6.5, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 14, height: 14)
                            .background(Circle().fill(Theme.accentB))
                            .overlay(Circle().stroke(Color(hex: 0x141026), lineWidth: 1.5))
                            .offset(x: 3, y: 3)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(isHidden ? Theme.textSecondary : Theme.textPrimary)
                        .lineLimit(1)
                    Text(isHidden ? "已隐藏".localized : detail)
                        .font(.system(size: 10))
                        .foregroundStyle(isHidden ? Theme.accentB.opacity(0.95) : Theme.textTertiary)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                PillToggle(isOn: isHidden, width: 36, height: 22)
            }
            .padding(.horizontal, 10)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(
                        isHidden
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [Theme.accentA.opacity(0.20), Theme.accentB.opacity(0.10)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            : AnyShapeStyle(hovering ? Color.white.opacity(0.075) : Color.white.opacity(0.045))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        isHidden ? Theme.accentA.opacity(0.40) : Color.white.opacity(hovering ? 0.16 : 0.07),
                        lineWidth: 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityIdentifier(identifier)
        .accessibilityLabel("\(name)，\(isHidden ? "已隐藏".localized : "显示中".localized)")
        .accessibilityValue(isHidden ? "已隐藏".localized : "显示中".localized)
    }
}

struct AppHideTile: View {
    let app: MenuBarApp
    let isHidden: Bool
    let action: () -> Void

    private var _hovering = State<Bool>(wrappedValue: false)
    private var hovering: Bool {
        get { _hovering.wrappedValue }
        nonmutating set { _hovering.wrappedValue = newValue }
    }

    private var subtitle: String {
        let countText = app.iconCount > 0 ? L10n.f("%1$d 个图标", app.iconCount) : "全部图标".localized
        let outsideText = app.isOutsideApplications ? "不在 Applications · ".localized : ""
        if isHidden {
            if app.isRunning {
                return app.iconCount > 0 ? L10n.f("已隐藏 · %1$@", countText) : "已隐藏 · 退出后恢复".localized
            }
            return app.iconCount > 0 ? L10n.f("已隐藏 · 启动后生效（%1$@）", countText) : "已隐藏 · 启动后生效".localized
        }
        if app.isRunning {
            return app.iconCount > 0 ? L10n.f("%1$@运行中 · %2$@", outsideText, countText) : L10n.f("%1$@运行中 · 隐藏全部图标", outsideText)
        }
        return app.iconCount > 0 ? L10n.f("未运行 · 上次识别到 %1$@", countText) : "未运行 · 启动后生效".localized
    }

    private var subtitleColor: Color {
        if isHidden { return Theme.accentB.opacity(0.95) }
        if app.isOutsideApplications { return Theme.amber }
        return Theme.textTertiary
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack(alignment: .bottomTrailing) {
                    Image(nsImage: app.icon)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 30, height: 30)
                        .opacity(isHidden ? 0.55 : 1)
                    if isHidden {
                        Image(systemName: "eye.slash.fill")
                            .font(.system(size: 6.5, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(width: 14, height: 14)
                            .background(Circle().fill(Theme.accentB))
                            .overlay(Circle().stroke(Color(hex: 0x141026), lineWidth: 1.5))
                            .offset(x: 4, y: 3)
                    }
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(app.name)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(isHidden ? Theme.textSecondary : Theme.textPrimary)
                        .lineLimit(1)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(subtitleColor)
                        .lineLimit(1)
                }
                Spacer(minLength: 2)
                PillToggle(isOn: isHidden, width: 36, height: 22)
            }
            .padding(.horizontal, 10)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(
                        isHidden
                            ? AnyShapeStyle(
                                LinearGradient(
                                    colors: [Theme.accentA.opacity(0.20), Theme.accentB.opacity(0.10)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            : AnyShapeStyle(hovering ? Color.white.opacity(0.075) : Color.white.opacity(0.045))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        isHidden ? Theme.accentA.opacity(0.40) : Color.white.opacity(hovering ? 0.16 : 0.07),
                        lineWidth: 1
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityIdentifier("hide-app-\(app.bundleID)")
        .accessibilityLabel(
            "\(app.name)，"
                + (app.iconCount > 0 ? L10n.f("%1$d 个图标，", app.iconCount) : "")
                + (isHidden ? "已隐藏".localized : "显示中".localized)
        )
        .accessibilityValue(isHidden ? "已隐藏".localized : "显示中".localized)
        .help(
            app.isOutsideApplications
                ? "该应用不在 Applications 文件夹中。隐藏生效时 macOS 会强制隐藏它：可以先将它设为隐藏，或把它移到「应用程序」后重新打开。".localized
                : (app.iconCount > 1 ? L10n.f("该应用发布了 %1$d 个菜单栏图标，隐藏时会一起隐藏。", app.iconCount) : "")
        )
    }
}

struct AddAppTile: View {
    let action: () -> Void
    private var _hovering = State<Bool>(wrappedValue: false)
    private var hovering: Bool {
        get { _hovering.wrappedValue }
        nonmutating set { _hovering.wrappedValue = newValue }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            Theme.textTertiary,
                            style: StrokeStyle(lineWidth: 1.2, dash: [4, 3])
                        )
                        .frame(width: 32, height: 30)
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.textSecondary)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text("添加其他应用…".localized)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Text("从正在运行的应用中选择".localized)
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textTertiary)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 10)
            .frame(height: 58)
            .background(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .fill(Color.white.opacity(hovering ? 0.055 : 0.025))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(
                        Color.white.opacity(hovering ? 0.16 : 0.08),
                        style: StrokeStyle(lineWidth: 1, dash: [5, 4])
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: 15, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .accessibilityIdentifier("add-app")
    }
}

// MARK: - App picker sheet

struct AppPickerSheet: View {
    @EnvironmentObject var model: AppModel
    let onClose: () -> Void
    private var _query = State<String>(wrappedValue: "")
    private var query: String {
        get { _query.wrappedValue }
        nonmutating set { _query.wrappedValue = newValue }
    }

    private var filtered: [MenuBarApp] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return model.otherApps
        }
        let q = query.lowercased()
        return model.otherApps.filter {
            $0.name.lowercased().contains(q) || $0.bundleID.lowercased().contains(q)
        }
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x131A38), Theme.bgMid, Theme.bgBottom],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(Theme.accentA.opacity(0.26))
                .frame(width: 360, height: 360)
                .blur(radius: 110)
                .offset(x: 190, y: -170)
            Circle()
                .fill(Theme.accentB.opacity(0.18))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: -210, y: 190)

            VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("添加要隐藏的应用".localized)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.textPrimary)
                    Text("选择一个正在运行的应用，它会被加入列表并立即隐藏。".localized)
                        .font(.system(size: 11.5))
                        .foregroundStyle(Theme.textSecondary)
                }
                Spacer()
                Button {
                    onClose()
                } label: {
                    Image(systemName: "xmark")
                }
                .buttonStyle(IconButtonStyle())
                .accessibilityIdentifier("picker-close")
            }

            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Theme.textTertiary)
                TextField("搜索应用名称或 Bundle ID".localized, text: _query.projectedValue)
                    .textFieldStyle(.plain)
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.textPrimary)
                    .accessibilityIdentifier("picker-search")
            }
            .padding(.horizontal, 11)
            .frame(height: 36)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(Color.white.opacity(0.06)))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(Color.white.opacity(0.09), lineWidth: 1))

            if filtered.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 22, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                    Text("没有找到更多可添加的应用".localized)
                        .font(.system(size: 12.5, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Text("若目标应用尚未运行，请先启动它，再回到这里添加。".localized)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.textTertiary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVStack(spacing: 7) {
                        ForEach(filtered) { app in
                            HStack(spacing: 10) {
                                Image(nsImage: app.icon)
                                    .resizable()
                                    .interpolation(.high)
                                    .frame(width: 30, height: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(app.name)
                                        .font(.system(size: 12.5, weight: .semibold))
                                        .foregroundStyle(Theme.textPrimary)
                                    Text(app.bundleID)
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(Theme.textTertiary)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 8)
                                Button {
                                    model.addAppToHide(app.bundleID)
                                    onClose()
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "eye.slash.fill")
                                            .font(.system(size: 9.5, weight: .semibold))
                                        Text("添加并隐藏".localized)
                                    }
                                }
                                .buttonStyle(SoftButtonStyle())
                                .accessibilityIdentifier("picker-add-\(app.bundleID)")
                            }
                            .padding(.horizontal, 10)
                            .frame(height: 52)
                            .background(RoundedRectangle(cornerRadius: 13, style: .continuous).fill(Color.white.opacity(0.045)))
                            .overlay(RoundedRectangle(cornerRadius: 13, style: .continuous).strokeBorder(Color.white.opacity(0.07), lineWidth: 1))
                        }
                    }
                    .padding(.vertical, 2)
                }
            }

            HStack(spacing: 5) {
                Image(systemName: "info.circle")
                    .font(.system(size: 9.5, weight: .semibold))
                Text("同一个应用的多个菜单栏图标会一起隐藏；退出「菜单栏工坊」后自动恢复。".localized)
                    .font(.system(size: 10))
            }
            .foregroundStyle(Theme.textTertiary)
            }
            .padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 500, height: 470)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color.white.opacity(0.22), Color.white.opacity(0.05)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 1
                )
        )
        .shadow(color: Color.black.opacity(0.48), radius: 42, x: 0, y: 26)
        .preferredColorScheme(.dark)
    }
}
