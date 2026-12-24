import SwiftUI
import AppKit

// MARK: - Toggle

/// A custom pill switch. Wrap it in a Button together with the row content so
/// the whole tile is clickable.
struct PillToggle: View {
    let isOn: Bool
    var width: CGFloat = 42
    var height: CGFloat = 25

    var body: some View {
        ZStack(alignment: isOn ? .trailing : .leading) {
            Capsule()
                .fill(
                    isOn
                        ? AnyShapeStyle(LinearGradient(colors: [Theme.accentA, Theme.accentB], startPoint: .leading, endPoint: .trailing))
                        : AnyShapeStyle(Color.white.opacity(0.13))
                )
                .frame(width: width, height: height)
                .overlay(
                    Capsule()
                        .strokeBorder(Color.white.opacity(isOn ? 0.30 : 0.10), lineWidth: 1)
                )
            Circle()
                .fill(Color.white)
                .frame(width: height - 6, height: height - 6)
                .padding(3)
                .shadow(color: Color.black.opacity(0.32), radius: 2.5, x: 0, y: 1)
        }
        .frame(width: width, height: height)
        .animation(.spring(response: 0.26, dampingFraction: 0.78), value: isOn)
    }
}

// MARK: - Slider

/// A draggable gradient track. Updates its binding continuously while dragging.
struct GradientSlider: View {
    @Binding var value: Double
    let range: ClosedRange<Double>
    var step: Double = 1
    var colors: [Color] = [Theme.accentA, Theme.accentB]
    var label: String = ""
    var onEditingChanged: (Bool) -> Void = { _ in }

    // Not private: a private stored property makes the synthesized
    // memberwise initializer private, breaking call sites in other
    // files (CI run #9). Same for the other views' _state storage.
    var _isDragging = State<Bool>(wrappedValue: false)
    private var isDragging: Bool {
        get { _isDragging.wrappedValue }
        nonmutating set { _isDragging.wrappedValue = newValue }
    }

    var body: some View {
        GeometryReader { geo in
            let width = max(geo.size.width, 1)
            let thumb: CGFloat = 22
            let track: CGFloat = 8
            let usable = max(width - thumb, 1)
            let span = range.upperBound - range.lowerBound
            let fraction = span > 0 ? (value - range.lowerBound) / span : 0
            let clampedFraction = CGFloat(min(max(fraction, 0), 1))
            let thumbCenter = thumb / 2 + usable * clampedFraction
            let fillWidth = max(track, usable * clampedFraction)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.white.opacity(0.09))
                    .frame(height: track)
                    .padding(.horizontal, thumb / 2)

                Capsule()
                    .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                    .frame(width: fillWidth, height: track)
                    .offset(x: thumb / 2)
                    .shadow(color: (colors.first ?? .clear).opacity(0.55), radius: 6, x: 0, y: 0)

                Circle()
                    .fill(Color.white)
                    .frame(width: thumb, height: thumb)
                    .overlay(Circle().stroke(Color.white.opacity(0.9), lineWidth: 1))
                    .shadow(color: .black.opacity(0.35), radius: 5, x: 0, y: 2)
                    .shadow(color: (colors.first ?? .white).opacity(isDragging ? 0.8 : 0.3), radius: isDragging ? 9 : 5, x: 0, y: 0)
                    .scaleEffect(isDragging ? 1.1 : 1.0)
                    .offset(x: thumbCenter - thumb / 2)
                    .animation(.easeOut(duration: 0.15), value: isDragging)
            }
            .frame(width: width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { gesture in
                        if !isDragging {
                            isDragging = true
                            onEditingChanged(true)
                        }
                        updateValue(at: gesture.location.x, width: width, thumb: thumb)
                    }
                    .onEnded { _ in
                        isDragging = false
                        onEditingChanged(false)
                    }
            )
        }
        .frame(height: 30)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(label.isEmpty ? "滑块".localized : label))
        .accessibilityValue(Text(L10n.f("%1$d 点", Int(value.rounded()))))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment:
                value = min(max(value + step, range.lowerBound), range.upperBound)
            case .decrement:
                value = min(max(value - step, range.lowerBound), range.upperBound)
            @unknown default:
                break
            }
            onEditingChanged(false)
        }
    }

    private func updateValue(at x: CGFloat, width: CGFloat, thumb: CGFloat) {
        let usable = max(width - thumb, 1)
        let fraction = min(max((x - thumb / 2) / usable, 0), 1)
        let raw = range.lowerBound + Double(fraction) * (range.upperBound - range.lowerBound)
        let stepped = (raw / step).rounded() * step
        let clamped = min(max(stepped, range.lowerBound), range.upperBound)
        if clamped != value {
            value = clamped
        }
    }
}

// MARK: - Buttons

struct AccentButtonStyle: ButtonStyle {
    var colors: [Color] = [Theme.accentA, Theme.accentB]

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 15)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.22), lineWidth: 1)
            )
            .shadow(color: (colors.first ?? .clear).opacity(0.38), radius: 12, x: 0, y: 5)
            .opacity(configuration.isPressed ? 0.72 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct SoftButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, 13)
            .frame(height: 34)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.white.opacity(configuration.isPressed ? 0.14 : 0.075))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
            )
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

struct IconButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(Theme.textSecondary)
            .frame(width: 28, height: 28)
            .background(Circle().fill(Color.white.opacity(configuration.isPressed ? 0.12 : 0.055)))
            .overlay(Circle().strokeBorder(Color.white.opacity(0.09), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

// MARK: - Small pieces

struct IconBadge: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 32
    var dimmed: Bool = false

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [tint.opacity(dimmed ? 0.16 : 0.32), tint.opacity(dimmed ? 0.05 : 0.11)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
            RoundedRectangle(cornerRadius: size * 0.30, style: .continuous)
                .strokeBorder(tint.opacity(dimmed ? 0.20 : 0.40), lineWidth: 1)
            Image(systemName: symbol)
                .font(.system(size: size * 0.44, weight: .semibold))
                .foregroundStyle(Color.white.opacity(dimmed ? 0.50 : 0.94))
        }
        .frame(width: size, height: size)
    }
}

struct StatusDot: View {
    var color: Color = Theme.green
    var size: CGFloat = 7
    var _pulsing = State<Bool>(wrappedValue: false)
    private var pulsing: Bool {
        get { _pulsing.wrappedValue }
        nonmutating set { _pulsing.wrappedValue = newValue }
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(color.opacity(0.35))
                .frame(width: size * 2, height: size * 2)
                .scaleEffect(pulsing ? 1.8 : 0.5)
                .opacity(pulsing ? 0 : 1)
            Circle()
                .fill(color)
                .frame(width: size, height: size)
        }
        .frame(width: size * 2, height: size * 2)
        .onAppear {
            withAnimation(.easeOut(duration: 1.9).repeatForever(autoreverses: false)) {
                pulsing = true
            }
        }
    }
}

struct PillLabel: View {
    let text: String
    var symbol: String? = nil
    var color: Color = Theme.textSecondary

    var body: some View {
        HStack(spacing: 5) {
            if let symbol = symbol {
                Image(systemName: symbol).font(.system(size: 9.5, weight: .semibold))
            }
            Text(text).font(.system(size: 10.5, weight: .semibold))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 9)
        .frame(height: 24)
        .background(Capsule().fill(Color.white.opacity(0.065)))
        .overlay(Capsule().strokeBorder(Color.white.opacity(0.10), lineWidth: 1))
    }
}

struct InfoRow: View {
    let symbol: String
    let title: String
    let detail: String
    var tint: Color = Theme.accentA

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            IconBadge(symbol: symbol, tint: tint, size: 32)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(Theme.textSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}

/// Simple wrapping layout for app chips and tags.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var rowHeight: CGFloat = 0
        var maxX: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0 && x + size.width > maxWidth {
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            maxX = max(maxX, x - spacing)
        }
        return CGSize(width: min(maxX, maxWidth), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var x = bounds.minX
        var y = bounds.minY
        var rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX && x + size.width > bounds.minX + maxWidth {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), anchor: .topLeading, proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
