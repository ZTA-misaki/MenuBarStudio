import SwiftUI
import AppKit

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0,
            opacity: opacity
        )
    }
}

enum Theme {
    static let bgTop = Color(hex: 0x090D1A)
    static let bgMid = Color(hex: 0x0C1124)
    static let bgBottom = Color(hex: 0x100B20)

    static let accentA = Color(hex: 0x7C8CFF)
    static let accentB = Color(hex: 0xC084FC)
    static let accentC = Color(hex: 0x5EEAD4)

    static let textPrimary = Color.white.opacity(0.95)
    static let textSecondary = Color.white.opacity(0.60)
    static let textTertiary = Color.white.opacity(0.36)

    static let green = Color(hex: 0x32D74B)
    static let red = Color(hex: 0xFF6B6B)
    static let amber = Color(hex: 0xFFD166)

    static let accentGradient = LinearGradient(
        colors: [accentA, accentB],
        startPoint: .leading,
        endPoint: .trailing
    )

    static let cardTop = Color.white.opacity(0.080)
    static let cardBottom = Color.white.opacity(0.028)
    static let cardStrokeTop = Color.white.opacity(0.17)
    static let cardStrokeBottom = Color.white.opacity(0.045)
}

/// Full-window ambient background: deep navy with soft colour glows.
struct AppBackground: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Theme.bgTop, Theme.bgMid, Theme.bgBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                Circle()
                    .fill(Theme.accentA.opacity(0.26))
                    .frame(width: 560, height: 560)
                    .blur(radius: 150)
                    .position(x: geo.size.width * 0.82, y: geo.size.height * 0.02)
                Circle()
                    .fill(Theme.accentB.opacity(0.18))
                    .frame(width: 480, height: 480)
                    .blur(radius: 140)
                    .position(x: geo.size.width * 0.24, y: geo.size.height * 1.04)
                Circle()
                    .fill(Theme.accentC.opacity(0.09))
                    .frame(width: 400, height: 400)
                    .blur(radius: 130)
                    .position(x: geo.size.width * 0.94, y: geo.size.height * 0.88)
            }
        }
        .ignoresSafeArea()
    }
}

/// Frosted-glass card used for the main content panels.
struct GlassCard<Content: View>: View {
    var padding: CGFloat = 20
    var cornerRadius: CGFloat = 22
    var tint: Color? = nil
    let content: Content

    init(padding: CGFloat = 20, cornerRadius: CGFloat = 22, tint: Color? = nil, @ViewBuilder content: () -> Content) {
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Theme.cardTop, Theme.cardBottom],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    if let tint = tint {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [tint.opacity(0.18), tint.opacity(0.01)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                    }
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [Theme.cardStrokeTop, Theme.cardStrokeBottom],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
            )
            .shadow(color: Color.black.opacity(0.30), radius: 22, x: 0, y: 14)
    }
}

struct SectionCaption: View {
    let title: String
    let detail: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
            Text(detail)
                .font(.system(size: 11))
                .foregroundStyle(Theme.textTertiary)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 2)
    }
}

/// The app icon from the bundle, with a graceful fallback while developing.
struct BrandMark: View {
    var size: CGFloat = 44

    var body: some View {
        Image(nsImage: NSApp.applicationIconImage)
            .resizable()
            .interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .frame(width: size, height: size)
    }
}
