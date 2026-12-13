import SwiftUI
import PanchapakshiCore

enum Theme {
    static let bg = Color(hex: 0x110C26)
    static let bgTop = Color(hex: 0x2A1D5C)
    static let card = Color(hex: 0x1B1538)
    static let card2 = Color(hex: 0x231C46)
    static let ink = Color(hex: 0xF6EFDD)
    static let muted = Color(hex: 0xA39CC0)
    static let line = Color.white.opacity(0.08)
    static let gold = Color(hex: 0xF0B54A)
    static let onChip = Color(hex: 0x120D27)
    static let danger = Color(hex: 0xE8667F)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: opacity)
    }
}

extension Bird {
    var color: Color {
        switch self {
        case .vulture: Color(hex: 0xF0B54A)
        case .owl: Color(hex: 0xDFE2EF)
        case .crow: Color(hex: 0xEF7A62)
        case .cock: Color(hex: 0x5FD08F)
        case .peacock: Color(hex: 0x3FC0CF)
        }
    }
}

extension Activity {
    var color: Color {
        switch self {
        case .rule: Color(hex: 0xF2C14E)
        case .eat: Color(hex: 0x5FD08F)
        case .walk: Color(hex: 0x62AEF0)
        case .sleep: Color(hex: 0xA593EA)
        case .die: Color(hex: 0xE8667F)
        }
    }
}

extension Rating {
    var color: Color {
        switch self {
        case .excellent: Color(hex: 0xF2C14E)
        case .good: Color(hex: 0x5FD08F)
        case .fair: Color(hex: 0x62AEF0)
        case .weak: Color(hex: 0xA593EA)
        case .avoid: Color(hex: 0xE8667F)
        }
    }
}

extension Font {
    static func display(_ size: CGFloat, weight: Font.Weight = .semibold) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

struct AppBackground: View {
    var body: some View {
        ZStack {
            Theme.bg
            RadialGradient(colors: [Theme.bgTop, Theme.bg], center: .top, startRadius: 0, endRadius: 560)
        }
        .ignoresSafeArea()
    }
}

struct BirdGlyph: View {
    let bird: Bird
    var size: CGFloat = 28
    var tint: Color?

    var body: some View {
        Image(bird.glyph)
            .renderingMode(.template)
            .resizable()
            .interpolation(.high)
            .scaledToFit()
            .frame(width: size, height: size)
            .foregroundStyle(tint ?? bird.color)
            .accessibilityLabel(bird.name)
    }
}

struct Chip: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color, in: Capsule())
            .foregroundStyle(Theme.onChip)
            .fixedSize()
    }
}

struct ActivityChip: View {
    let activity: Activity
    var body: some View { Chip(text: activity.name, color: activity.color) }
}

struct RatingChip: View {
    let rating: Rating
    var body: some View { Chip(text: rating.label, color: rating.color) }
}

struct Pill<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        HStack(spacing: 6) { content }
            .font(.footnote)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Theme.card, in: Capsule())
            .overlay(Capsule().stroke(Theme.line))
            .fixedSize()
    }
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 16
    var fill: AnyShapeStyle = AnyShapeStyle(Theme.card)
    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(Theme.line))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(CardStyle(padding: padding)) }
    func card<S: ShapeStyle>(padding: CGFloat = 16, fill: S) -> some View {
        modifier(CardStyle(padding: padding, fill: AnyShapeStyle(fill)))
    }
}

struct SectionTitle: View {
    let text: String
    var body: some View {
        Text(text).font(.display(18)).foregroundStyle(Theme.ink)
    }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .background(Theme.gold.opacity(configuration.isPressed ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .foregroundStyle(Color(hex: 0x1A1205))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

/// Moon phase glyph drawn from the Moon–Sun elongation.
struct MoonPhase: View {
    let elongation: Double
    var size: CGFloat = 16

    var body: some View {
        Canvas { ctx, sz in
            let r = sz.width / 2 - 0.5
            let c = CGPoint(x: sz.width / 2, y: sz.height / 2)
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0x3B3366)))
            let k = cos(elongation * .pi / 180)        // 1 new, -1 full
            let waxing = elongation < 180
            var p = Path()
            // Lit limb: right half when waxing, left when waning.
            p.addArc(center: c, radius: r, startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: !waxing)
            let rx = r * abs(k)
            let rect = CGRect(x: c.x - rx, y: c.y - r, width: 2 * rx, height: 2 * r)
            var term = Path(ellipseIn: rect)
            if k > 0 {
                // Crescent: lit half minus terminator ellipse.
                p.closeSubpath()
                let lit = p.subtracting(term)
                ctx.fill(lit, with: .color(Theme.ink))
            } else {
                p.closeSubpath()
                term = term.union(p)
                ctx.fill(term, with: .color(Theme.ink))
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

extension Date {
    func time(in tz: TimeZone) -> String {
        formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: tz))
    }

    func dayTitle(in tz: TimeZone) -> String {
        var f = Date.FormatStyle.dateTime.weekday(.wide).day().month(.abbreviated)
        f.timeZone = tz
        return formatted(f)
    }
}

extension TimeInterval {
    var countdown: String {
        let m = max(0, Int(self / 60))
        return m >= 60 ? "\(m / 60)h \(m % 60)m" : "\(m) min"
    }
}
