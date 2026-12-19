import SwiftUI

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

/// Графитовая палитра.
enum Palette {
    static let ink = Color(hex: 0x0E0F11)
    static let graphite = Color(hex: 0x1A1B1F)
    static let slate = Color(hex: 0x2B2D33)
    static let steel = Color(hex: 0x4A4E57)
    static let mist = Color(hex: 0x8D929C)
    static let silver = Color(hex: 0xD7DBE1)
    static let snow = Color(hex: 0xF2F3F5)
    static let warn = Color(hex: 0xE08A7A)
    static let calm = Color(hex: 0xA9C6B6)
}

/// Тёмный графитовый фон с мягкими бликами — чтобы стеклу было что преломлять.
struct GraphiteBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0x1D1E22), Palette.ink],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle()
                .fill(Color(hex: 0x646B77).opacity(0.32))
                .frame(width: 360)
                .blur(radius: 90)
                .offset(x: -150, y: -320)
            Circle()
                .fill(Color(hex: 0x3B4049).opacity(0.55))
                .frame(width: 320)
                .blur(radius: 100)
                .offset(x: 170, y: 120)
            Circle()
                .fill(Color(hex: 0x858C98).opacity(0.16))
                .frame(width: 240)
                .blur(radius: 80)
                .offset(x: -70, y: 400)
        }
        .ignoresSafeArea()
    }
}

struct GlassCard: ViewModifier {
    var radius: CGFloat
    var padding: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassEffect(.regular.tint(Color.white.opacity(0.025)), in: .rect(cornerRadius: radius))
    }
}

extension View {
    func glassCard(radius: CGFloat = 28, padding: CGFloat = 20) -> some View {
        modifier(GlassCard(radius: radius, padding: padding))
    }
}
