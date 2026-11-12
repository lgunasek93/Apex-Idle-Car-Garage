import SwiftUI

/// Neon-underground palette.
enum Neon {
    static let bg = Color(red: 0.035, green: 0.035, blue: 0.07)
    static let panel = Color(red: 0.085, green: 0.085, blue: 0.15)
    static let panelHi = Color(red: 0.13, green: 0.13, blue: 0.22)
    static let pink = Color(red: 1.0, green: 0.18, blue: 0.58)
    static let cyan = Color(red: 0.0, green: 0.9, blue: 1.0)
    static let lime = Color(red: 0.71, green: 1.0, blue: 0.24)
    static let amber = Color(red: 1.0, green: 0.69, blue: 0.13)
    static let purple = Color(red: 0.66, green: 0.36, blue: 1.0)
    static let red = Color(red: 1.0, green: 0.25, blue: 0.3)
    static let dim = Color.white.opacity(0.55)
}

func nFont(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

extension View {
    func glow(_ color: Color, radius: CGFloat = 8) -> some View {
        shadow(color: color.opacity(0.75), radius: radius)
            .shadow(color: color.opacity(0.35), radius: radius * 2)
    }

    func panel(_ stroke: Color = Color.white.opacity(0.08), radius: CGFloat = 16) -> some View {
        background(Neon.panel, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .strokeBorder(stroke, lineWidth: 1)
            )
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct NeonBar: View {
    var value: Double
    var color: Color
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            let v = min(1, max(0, value))
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(color)
                    .frame(width: v <= 0 ? 0 : max(height, geo.size.width * v))
                    .shadow(color: color.opacity(0.8), radius: 4)
            }
        }
        .frame(height: height)
    }
}

struct CostButton: View {
    var title: String
    var cost: String? = nil
    var color: Color = Neon.lime
    var enabled: Bool = true
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 1) {
                Text(title).font(nFont(11, .heavy))
                if let cost {
                    Text(cost).font(nFont(14, .black)).monospacedDigit()
                }
            }
            .lineLimit(1)
            .foregroundStyle(enabled ? Color.black : Color.white.opacity(0.4))
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minWidth: 86)
            .background(
                enabled ? color : Color.white.opacity(0.08),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .shadow(color: enabled ? color.opacity(0.55) : .clear, radius: 6)
        }
        .buttonStyle(PressStyle())
        .disabled(!enabled)
    }
}

struct IconBadge: View {
    var symbol: String
    var color: Color
    var size: CGFloat = 44

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(color.opacity(0.14))
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .strokeBorder(color.opacity(0.5), lineWidth: 1)
            )
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: size * 0.45, weight: .bold))
                    .foregroundStyle(color)
            )
            .frame(width: size, height: size)
    }
}

struct Chip: View {
    var icon: String
    var text: String
    var color: Color

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold))
            Text(text).font(nFont(12, .heavy)).monospacedDigit()
        }
        .lineLimit(1)
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.13), in: Capsule())
        .overlay(Capsule().strokeBorder(color.opacity(0.4), lineWidth: 1))
    }
}

struct SegmentBar: View {
    var items: [String]
    @Binding var selection: Int
    var color: Color = Neon.cyan

    var body: some View {
        HStack(spacing: 4) {
            ForEach(items.indices, id: \.self) { i in
                Button {
                    selection = i
                } label: {
                    Text(items[i])
                        .font(nFont(13, .heavy))
                        .foregroundStyle(selection == i ? Color.black : Color.white.opacity(0.7))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            selection == i ? color : Color.clear,
                            in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                        )
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(4)
        .panel(radius: 14)
    }
}

struct SectionTitle: View {
    var text: String
    var color: Color = Neon.pink

    var body: some View {
        HStack(spacing: 8) {
            Capsule().fill(color).frame(width: 4, height: 16).glow(color, radius: 4)
            Text(text.uppercased())
                .font(nFont(13, .black))
                .kerning(1.2)
                .foregroundStyle(.white)
            Spacer()
        }
        .padding(.top, 6)
    }
}
