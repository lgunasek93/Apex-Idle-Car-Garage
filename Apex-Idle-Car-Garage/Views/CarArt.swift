import SwiftUI

// Side-profile cars drawn entirely in code. Everything is laid out in a
// 300 × 110 design space (car faces right) and scaled to fit the view.

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

struct CarProfile {
    var body: [CGPoint]
    var window: [CGPoint]
    var pillars: [CGFloat]
    var head: CGPoint
    var tail: CGPoint
    /// Where a rear wing bolts on.
    var wing: CGPoint

    static func of(_ style: BodyStyle) -> CarProfile {
        switch style {
        case .hatch:
            CarProfile(
                body: [pt(12, 90), pt(10, 58), pt(22, 44), pt(48, 18), pt(150, 15), pt(198, 44),
                       pt(268, 50), pt(291, 62), pt(292, 90)],
                window: [pt(40, 44), pt(57, 23), pt(147, 21), pt(186, 44)],
                pillars: [108], head: pt(283, 60), tail: pt(13, 56), wing: pt(46, 19))
        case .wagon:
            CarProfile(
                body: [pt(10, 90), pt(8, 56), pt(14, 24), pt(24, 18), pt(165, 16), pt(208, 44),
                       pt(272, 50), pt(292, 62), pt(293, 90)],
                window: [pt(22, 44), pt(27, 24), pt(162, 22), pt(196, 44)],
                pillars: [78, 128], head: pt(284, 60), tail: pt(11, 52), wing: pt(30, 19))
        case .roadster:
            CarProfile(
                body: [pt(14, 90), pt(10, 64), pt(22, 52), pt(118, 50), pt(196, 50), pt(268, 54),
                       pt(290, 64), pt(291, 90)],
                window: [pt(180, 52), pt(164, 33), pt(170, 31), pt(198, 52)],
                pillars: [], head: pt(282, 63), tail: pt(13, 62), wing: pt(40, 52))
        case .coupe:
            CarProfile(
                body: [pt(10, 90), pt(8, 62), pt(18, 48), pt(64, 44), pt(104, 22), pt(158, 20),
                       pt(204, 46), pt(274, 52), pt(292, 64), pt(293, 90)],
                window: [pt(76, 45), pt(108, 26), pt(156, 24), pt(192, 46)],
                pillars: [134], head: pt(284, 62), tail: pt(11, 58), wing: pt(36, 47))
        case .muscle:
            CarProfile(
                body: [pt(8, 90), pt(5, 58), pt(14, 46), pt(58, 44), pt(92, 22), pt(150, 21),
                       pt(184, 46), pt(282, 48), pt(295, 58), pt(295, 90)],
                window: [pt(68, 45), pt(96, 26), pt(148, 25), pt(174, 46)],
                pillars: [124], head: pt(288, 58), tail: pt(8, 54), wing: pt(34, 46))
        case .wedge:
            CarProfile(
                body: [pt(10, 90), pt(7, 62), pt(16, 46), pt(86, 36), pt(128, 22), pt(162, 22),
                       pt(236, 52), pt(282, 62), pt(295, 74), pt(295, 90)],
                window: [pt(98, 40), pt(131, 26), pt(160, 26), pt(216, 51), pt(150, 48)],
                pillars: [], head: pt(280, 67), tail: pt(10, 58), wing: pt(38, 44))
        case .hyper:
            CarProfile(
                body: [pt(8, 90), pt(6, 66), pt(18, 48), pt(98, 36), pt(136, 25), pt(164, 25),
                       pt(230, 54), pt(286, 68), pt(297, 78), pt(297, 90)],
                window: [pt(110, 39), pt(139, 29), pt(162, 29), pt(210, 52), pt(152, 50)],
                pillars: [], head: pt(282, 72), tail: pt(9, 62), wing: pt(40, 46))
        }
    }
}

struct CarView: View {
    var style: BodyStyle
    var paint: Color
    var wing = false
    var underglow: Color = Neon.cyan
    var beatUp = false

    static let aspect: CGFloat = 300.0 / 110.0

    var body: some View {
        Canvas { ctx, size in
            var c = ctx
            let s = min(size.width / 300, size.height / 110)
            c.translateBy(x: (size.width - 300 * s) / 2, y: (size.height - 110 * s) / 2)
            c.scaleBy(x: s, y: s)
            draw(&c)
        }
        .aspectRatio(Self.aspect, contentMode: .fit)
    }

    private static func rounded(_ pts: [CGPoint], radius: CGFloat) -> Path {
        var path = Path()
        guard pts.count > 2 else { return path }
        let n = pts.count
        func mid(_ a: CGPoint, _ b: CGPoint) -> CGPoint { pt((a.x + b.x) / 2, (a.y + b.y) / 2) }
        path.move(to: mid(pts[n - 1], pts[0]))
        for i in 0..<n {
            path.addArc(tangent1End: pts[i], tangent2End: mid(pts[i], pts[(i + 1) % n]), radius: radius)
        }
        path.closeSubpath()
        return path
    }

    private func draw(_ c: inout GraphicsContext) {
        let prof = CarProfile.of(style)
        let body = Self.rounded(prof.body, radius: 7)
        let full = Path(CGRect(x: 0, y: 0, width: 300, height: 110))
        let wheelXs: [CGFloat] = [68, 232]
        let wheelY: CGFloat = 84

        // Underglow + ground shadow
        c.drawLayer { l in
            l.addFilter(.blur(radius: 7))
            l.fill(Path(ellipseIn: CGRect(x: 18, y: 95, width: 264, height: 16)),
                   with: .color(underglow.opacity(0.8)))
        }
        c.fill(Path(ellipseIn: CGRect(x: 28, y: 100, width: 244, height: 9)),
               with: .color(.black.opacity(0.65)))

        // Rear wing
        if wing {
            let w = prof.wing
            var struts = Path()
            struts.move(to: pt(w.x - 4, w.y + 2))
            struts.addLine(to: pt(w.x - 8, w.y - 15))
            struts.move(to: pt(w.x + 10, w.y + 2))
            struts.addLine(to: pt(w.x + 6, w.y - 15))
            c.stroke(struts, with: .color(Color(white: 0.12)), lineWidth: 3)
            let plane = Path(roundedRect: CGRect(x: w.x - 30, y: w.y - 20, width: 52, height: 6),
                             cornerRadius: 3)
            c.fill(plane, with: .color(Color(white: 0.1)))
            c.stroke(plane, with: .color(paint.opacity(0.9)), lineWidth: 1)
            c.fill(Path(roundedRect: CGRect(x: w.x - 32, y: w.y - 25, width: 5, height: 14), cornerRadius: 2),
                   with: .color(paint))
        }

        // Body
        c.fill(body, with: .color(paint))
        c.drawLayer { l in
            l.clip(to: body)
            l.fill(full, with: .linearGradient(
                Gradient(colors: [.white.opacity(0.32), .clear, .black.opacity(0.5)]),
                startPoint: pt(150, 12), endPoint: pt(150, 94)))

            if beatUp {
                let rust = Color(red: 0.5, green: 0.24, blue: 0.08)
                l.fill(Path(CGRect(x: 222, y: 40, width: 75, height: 44)),
                       with: .color(Color(white: 0.42).opacity(0.85)))
                l.fill(Path(ellipseIn: CGRect(x: 26, y: 64, width: 30, height: 13)), with: .color(rust.opacity(0.85)))
                l.fill(Path(ellipseIn: CGRect(x: 118, y: 66, width: 22, height: 9)), with: .color(rust.opacity(0.8)))
                l.fill(Path(ellipseIn: CGRect(x: 170, y: 52, width: 14, height: 7)), with: .color(rust.opacity(0.7)))
            }

            // Shoulder highlight, side skirt, wheel arches
            l.fill(Path(CGRect(x: 0, y: 60, width: 300, height: 1.5)), with: .color(.white.opacity(0.16)))
            l.fill(Path(CGRect(x: 0, y: 82, width: 300, height: 10)), with: .color(.black.opacity(0.6)))
            for x in wheelXs {
                l.fill(Path(ellipseIn: CGRect(x: x - 27, y: wheelY - 27, width: 54, height: 54)),
                       with: .color(Color(white: 0.03)))
            }
            if let door = prof.pillars.first {
                l.fill(Path(CGRect(x: door + 14, y: 46, width: 1, height: 36)), with: .color(.black.opacity(0.35)))
            }
        }

        // Glass
        let glass = Self.rounded(prof.window, radius: 4)
        c.fill(glass, with: .linearGradient(
            Gradient(colors: [Color(red: 0.3, green: 0.5, blue: 0.66), Color(red: 0.04, green: 0.06, blue: 0.13)]),
            startPoint: pt(150, 18), endPoint: pt(150, 50)))
        c.drawLayer { l in
            l.clip(to: glass)
            for x in prof.pillars {
                l.fill(Path(CGRect(x: x - 2.5, y: 10, width: 5, height: 44)), with: .color(paint))
                l.fill(Path(CGRect(x: x - 2.5, y: 10, width: 5, height: 44)), with: .color(.black.opacity(0.25)))
            }
        }
        c.stroke(body, with: .color(.black.opacity(0.55)), lineWidth: 1)

        // Lights
        c.drawLayer { l in
            l.addFilter(.blur(radius: 5))
            l.fill(Path(ellipseIn: CGRect(x: prof.head.x - 8, y: prof.head.y - 8, width: 22, height: 16)),
                   with: .color(Color(red: 1, green: 0.95, blue: 0.7).opacity(0.9)))
            l.fill(Path(ellipseIn: CGRect(x: prof.tail.x - 12, y: prof.tail.y - 7, width: 20, height: 14)),
                   with: .color(Color.red.opacity(0.9)))
        }
        c.fill(Path(roundedRect: CGRect(x: prof.head.x - 5, y: prof.head.y - 3, width: 11, height: 6), cornerRadius: 2.5),
               with: .color(Color(red: 1, green: 0.98, blue: 0.85)))
        c.fill(Path(roundedRect: CGRect(x: prof.tail.x - 4, y: prof.tail.y - 3, width: 9, height: 6), cornerRadius: 2.5),
               with: .color(Color(red: 1, green: 0.15, blue: 0.2)))

        // Wheels
        for x in wheelXs {
            let centre = pt(x, wheelY)
            c.fill(Path(ellipseIn: CGRect(x: x - 22, y: wheelY - 22, width: 44, height: 44)),
                   with: .color(Color(white: 0.07)))
            c.stroke(Path(ellipseIn: CGRect(x: x - 21, y: wheelY - 21, width: 42, height: 42)),
                     with: .color(Color(white: 0.22)), lineWidth: 1)
            c.fill(Path(ellipseIn: CGRect(x: x - 14, y: wheelY - 14, width: 28, height: 28)),
                   with: .color(Color(white: 0.14)))
            var spokes = Path()
            for i in 0..<5 {
                let a = CGFloat(i) * (2 * .pi / 5) - .pi / 2
                spokes.move(to: centre)
                spokes.addLine(to: pt(x + cos(a) * 13, wheelY + sin(a) * 13))
            }
            let rim = beatUp ? Color(white: 0.5) : Color(white: 0.86)
            c.stroke(spokes, with: .color(rim), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
            c.stroke(Path(ellipseIn: CGRect(x: x - 14, y: wheelY - 14, width: 28, height: 28)),
                     with: .color(rim), lineWidth: 2.5)
            c.fill(Path(ellipseIn: CGRect(x: x - 4, y: wheelY - 4, width: 8, height: 8)),
                   with: .color(rim))
        }
    }
}

/// Convenience wrapper that reads a car's look (wing, rust) from game state.
struct GameCarView: View {
    @Environment(GameState.self) private var game
    let car: CarDef

    var body: some View {
        CarView(style: car.style, paint: car.paint, wing: game.carHasWing(car),
                underglow: car.glow, beatUp: game.carBeatUp(car))
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 18) {
            ForEach(GameData.cars) { car in
                CarView(style: car.style, paint: car.paint, wing: car.wing, underglow: car.glow,
                        beatUp: car.id == "mako")
                    .frame(height: 100)
            }
        }
        .padding()
    }
    .background(Neon.bg)
}
