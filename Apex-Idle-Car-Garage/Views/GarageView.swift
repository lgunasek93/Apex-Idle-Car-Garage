import SwiftUI

struct FloatText: Identifiable {
    let id = UUID()
    let text: String
    let pos: CGPoint
    let color: Color
    let big: Bool
}

/// Main screen: tap the car to wrench on the current job.
struct GarageView: View {
    @Environment(GameState.self) private var game
    @State private var floats: [FloatText] = []
    @State private var tapPulse = 0
    @State private var donePulse = 0

    var body: some View {
        VStack(spacing: 10) {
            GeometryReader { geo in
                scene(geo.size)
            }
            .frame(maxHeight: .infinity)
            JobPanel()
            JobPicker()
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 8)
        .sensoryFeedback(trigger: tapPulse) { _, _ in
            game.hapticsOn ? .impact(weight: .light) : nil
        }
        .sensoryFeedback(trigger: donePulse) { _, _ in
            game.hapticsOn ? .success : nil
        }
    }

    private func scene(_ size: CGSize) -> some View {
        let car = game.activeCar
        let lifted = game.equipLevel(.lift) >= 3
        let carW = min(size.width * 0.84, 380)
        let carH = carW / CarView.aspect
        let floorY = size.height * 0.84
        let carRect = CGRect(x: (size.width - carW) / 2, y: floorY - carH - (lifted ? 26 : 0),
                             width: carW, height: carH)
        let step = game.job.steps[game.jobStepIndex]
        let hot = CGPoint(x: carRect.minX + step.spot.x * carW, y: carRect.minY + step.spot.y * carH)

        return ZStack(alignment: .topLeading) {
            GarageBackdrop(roofFixed: game.equipLevel(.roof) > 0, signLevel: game.equipLevel(.roof))
            if lifted {
                LiftPosts(height: carH + 40)
                    .frame(width: carW * 0.92)
                    .position(x: size.width / 2, y: floorY - (carH + 40) / 2 + 8)
            }
            GameCarView(car: car)
                .frame(width: carW, height: carH)
                .phaseAnimator([1.0, 0.965, 1.0], trigger: tapPulse) { view, scale in
                    view.scaleEffect(scale, anchor: .bottom)
                } animation: { _ in .easeOut(duration: 0.07) }
                .position(x: carRect.midX, y: carRect.midY)
            HotSpot()
                .position(hot)
                .animation(.snappy(duration: 0.25), value: game.jobStepIndex)
                .animation(.snappy(duration: 0.25), value: game.selectedJobID)
            ForEach(floats) { item in
                FloatingLabel(item: item)
            }
            sceneChips
        }
        .frame(width: size.width, height: size.height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(Neon.purple.opacity(0.35), lineWidth: 1)
        )
        .contentShape(Rectangle())
        .onTapGesture { loc in
            handleTap(loc, hot: hot, sceneWidth: size.width, carTop: carRect.minY)
        }
    }

    private var sceneChips: some View {
        VStack {
            Spacer()
            HStack {
                Chip(icon: "person.2.fill", text: "Crew \(game.crewTotal)", color: Neon.cyan)
                Spacer()
                Chip(icon: "hand.tap.fill", text: Fmt.cash(game.tapValue) + "/tap", color: Neon.lime)
            }
            .padding(10)
        }
        .allowsHitTesting(false)
    }

    private func handleTap(_ loc: CGPoint, hot: CGPoint, sceneWidth: CGFloat, carTop: CGFloat) {
        let precise = hypot(loc.x - hot.x, loc.y - hot.y) < 46
        let result = game.tap(precise: precise)
        tapPulse += 1
        let jitter = CGPoint(x: loc.x + .random(in: -14...14), y: loc.y - 18)
        addFloat("+" + Fmt.cash(result.cash), at: jitter, color: precise ? Neon.amber : Neon.lime, big: precise)
        if result.completed {
            donePulse += 1
            addFloat("JOB DONE  +" + Fmt.cash(result.bonus),
                     at: CGPoint(x: sceneWidth / 2, y: carTop - 6), color: Neon.cyan, big: true)
        }
    }

    private func addFloat(_ text: String, at pos: CGPoint, color: Color, big: Bool) {
        let item = FloatText(text: text, pos: pos, color: color, big: big)
        floats.append(item)
        if floats.count > 24 { floats.removeFirst(floats.count - 24) }
        Task {
            try? await Task.sleep(for: .seconds(0.9))
            floats.removeAll { $0.id == item.id }
        }
    }
}

// MARK: - Scene pieces

private struct FloatingLabel: View {
    let item: FloatText
    @State private var go = false

    var body: some View {
        Text(item.text)
            .font(nFont(item.big ? 21 : 16, .black))
            .foregroundStyle(item.color)
            .shadow(color: item.color.opacity(0.8), radius: 5)
            .shadow(color: .black, radius: 1)
            .fixedSize()
            .position(x: item.pos.x, y: item.pos.y + (go ? -64 : 0))
            .opacity(go ? 0 : 1)
            .allowsHitTesting(false)
            .onAppear {
                withAnimation(.easeOut(duration: 0.85)) { go = true }
            }
    }
}

private struct HotSpot: View {
    @State private var pulse = false

    var body: some View {
        ZStack {
            Circle()
                .stroke(Neon.amber, lineWidth: 3)
                .frame(width: 54, height: 54)
                .scaleEffect(pulse ? 1.15 : 0.82)
                .opacity(pulse ? 0.35 : 1)
                .glow(Neon.amber, radius: 6)
            Circle()
                .fill(Neon.amber.opacity(0.22))
                .frame(width: 34, height: 34)
            Image(systemName: "wrench.adjustable.fill")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Neon.amber)
        }
        .allowsHitTesting(false)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.7).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

private struct LiftPosts: View {
    var height: CGFloat

    var body: some View {
        HStack {
            post
            Spacer()
            post
        }
        .frame(height: height)
        .allowsHitTesting(false)
    }

    private var post: some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(LinearGradient(colors: [Color(white: 0.28), Color(white: 0.1)], startPoint: .leading, endPoint: .trailing))
            .frame(width: 12)
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 2).fill(Neon.amber).frame(width: 12, height: 5).glow(Neon.amber, radius: 4)
            }
    }
}

/// Back wall, floor, neon sign and clutter — all vector drawn.
private struct GarageBackdrop: View {
    var roofFixed: Bool
    var signLevel: Int

    var body: some View {
        GeometryReader { geo in
            let size = geo.size
            ZStack(alignment: .topLeading) {
                Canvas { ctx, sz in drawRoom(&ctx, sz) }
                sign
                    .position(x: size.width * 0.4, y: size.height * 0.2)
                if !roofFixed {
                    RoofLeak(x: size.width * 0.035 + 23, floorY: size.height * 0.66 - 49)
                }
            }
        }
    }

    private var sign: some View {
        let lit = signLevel >= 2
        return VStack(alignment: .leading, spacing: -2) {
            Text("APEX")
                .font(.system(size: 44, weight: .black, design: .rounded))
                .italic()
                .foregroundStyle(lit ? Neon.pink : Neon.pink.opacity(0.55))
                .glow(Neon.pink, radius: lit ? 12 : 4)
            Text("UNDERGROUND GARAGE")
                .font(nFont(11, .black))
                .kerning(2.2)
                .foregroundStyle(lit ? Neon.cyan : Neon.cyan.opacity(0.5))
                .glow(Neon.cyan, radius: lit ? 6 : 2)
        }
        .phaseAnimator([1.0, 0.82, 1.0, 0.94]) { view, alpha in
            view.opacity(alpha)
        } animation: { _ in .easeInOut(duration: 1.3) }
        .allowsHitTesting(false)
    }

    private func drawRoom(_ ctx: inout GraphicsContext, _ size: CGSize) {
        let w = size.width, h = size.height
        let horizon = h * 0.66

        // Wall
        ctx.fill(Path(CGRect(x: 0, y: 0, width: w, height: horizon)), with: .linearGradient(
            Gradient(colors: [Color(red: 0.1, green: 0.07, blue: 0.19), Color(red: 0.05, green: 0.04, blue: 0.11)]),
            startPoint: .zero, endPoint: CGPoint(x: 0, y: horizon)))
        var bricks = Path()
        let rowH: CGFloat = 20
        var row = 0
        var y: CGFloat = 0
        while y < horizon {
            bricks.move(to: CGPoint(x: 0, y: y))
            bricks.addLine(to: CGPoint(x: w, y: y))
            var x: CGFloat = row % 2 == 0 ? 0 : 26
            while x < w {
                bricks.move(to: CGPoint(x: x, y: y))
                bricks.addLine(to: CGPoint(x: x, y: min(horizon, y + rowH)))
                x += 52
            }
            y += rowH
            row += 1
        }
        ctx.stroke(bricks, with: .color(.white.opacity(0.045)), lineWidth: 1)

        // Work-light cone
        var cone = Path()
        cone.move(to: CGPoint(x: w * 0.5 - 14, y: 0))
        cone.addLine(to: CGPoint(x: w * 0.5 + 14, y: 0))
        cone.addLine(to: CGPoint(x: w * 0.92, y: h))
        cone.addLine(to: CGPoint(x: w * 0.08, y: h))
        cone.closeSubpath()
        ctx.fill(cone, with: .linearGradient(
            Gradient(colors: [.white.opacity(0.11), .white.opacity(0.0)]),
            startPoint: CGPoint(x: w / 2, y: 0), endPoint: CGPoint(x: w / 2, y: h)))
        ctx.fill(Path(roundedRect: CGRect(x: w * 0.5 - 26, y: 0, width: 52, height: 9), cornerRadius: 3),
                 with: .color(Color(white: 0.75)))

        // Floor
        ctx.fill(Path(CGRect(x: 0, y: horizon, width: w, height: h - horizon)), with: .linearGradient(
            Gradient(colors: [Color(red: 0.11, green: 0.11, blue: 0.17), Color(red: 0.04, green: 0.04, blue: 0.07)]),
            startPoint: CGPoint(x: 0, y: horizon), endPoint: CGPoint(x: 0, y: h)))
        var lines = Path()
        for i in -6...6 {
            lines.move(to: CGPoint(x: w / 2 + CGFloat(i) * w * 0.07, y: horizon))
            lines.addLine(to: CGPoint(x: w / 2 + CGFloat(i) * w * 0.3, y: h))
        }
        ctx.stroke(lines, with: .color(.white.opacity(0.05)), lineWidth: 1)
        ctx.fill(Path(CGRect(x: 0, y: horizon - 1, width: w, height: 2)), with: .color(Neon.purple.opacity(0.55)))

        // Tire stack (left)
        for i in 0..<3 {
            let rect = CGRect(x: w * 0.035, y: horizon - 2 - CGFloat(i + 1) * 15, width: 46, height: 14)
            ctx.fill(Path(roundedRect: rect, cornerRadius: 6), with: .color(Color(white: 0.07)))
            ctx.stroke(Path(roundedRect: rect, cornerRadius: 6), with: .color(Color(white: 0.2)), lineWidth: 1)
        }

        // Toolbox (right)
        let box = CGRect(x: w - 78, y: horizon - 58, width: 60, height: 58)
        ctx.fill(Path(roundedRect: box, cornerRadius: 4), with: .color(Color(red: 0.55, green: 0.08, blue: 0.12)))
        for i in 0..<4 {
            let drawer = CGRect(x: box.minX + 5, y: box.minY + 6 + CGFloat(i) * 13, width: box.width - 10, height: 9)
            ctx.fill(Path(roundedRect: drawer, cornerRadius: 2), with: .color(.black.opacity(0.35)))
            ctx.fill(Path(CGRect(x: drawer.midX - 9, y: drawer.midY - 1, width: 18, height: 2)),
                     with: .color(Color(white: 0.8)))
        }
    }
}

/// Animated drip from the leaky roof onto the tire stack. Disappears once the roof is fixed.
private struct RoofLeak: View {
    var x: CGFloat
    var floorY: CGFloat

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.5) / 1.5
            ZStack {
                Ellipse()
                    .fill(Color(red: 0.4, green: 0.7, blue: 1.0).opacity(0.45))
                    .frame(width: 26, height: 5)
                    .position(x: x, y: floorY + 3)
                Capsule()
                    .fill(Color(red: 0.5, green: 0.8, blue: 1.0))
                    .frame(width: 3.5, height: 9)
                    .position(x: x, y: CGFloat(t * t) * floorY)
                    .opacity(t > 0.96 ? 0 : 0.9)
            }
        }
        .allowsHitTesting(false)
    }
}

// MARK: - Job UI

private struct JobPanel: View {
    @Environment(GameState.self) private var game

    var body: some View {
        let job = game.job
        let stepIdx = game.jobStepIndex
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: job.icon).foregroundStyle(Neon.amber)
                Text(job.name).font(nFont(17, .black)).foregroundStyle(.white)
                Spacer()
                Text("+" + Fmt.cash(game.jobBonus))
                    .font(nFont(15, .black))
                    .foregroundStyle(Neon.lime)
            }
            NeonBar(value: game.jobProgress / Double(job.taps), color: Neon.amber, height: 10)
            HStack {
                Text("Step \(stepIdx + 1)/\(job.steps.count) · \(job.steps[stepIdx].name)")
                    .font(nFont(12, .bold))
                    .foregroundStyle(Neon.dim)
                Spacer()
                Text("Hit the wrench for ×2")
                    .font(nFont(11, .bold))
                    .foregroundStyle(Neon.amber.opacity(0.9))
            }
        }
        .padding(12)
        .panel()
    }
}

private struct JobPicker: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(GameData.jobs) { job in
                        chip(job).id(job.id)
                    }
                }
            }
            .onAppear { proxy.scrollTo(game.selectedJobID, anchor: .center) }
            .onChange(of: game.selectedJobID) { _, id in
                withAnimation { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }

    private func chip(_ job: JobDef) -> some View {
        let unlocked = game.level >= job.unlockLevel
        let selected = game.selectedJobID == job.id
        return Button {
            game.selectJob(job)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: unlocked ? job.icon : "lock.fill")
                    .font(.system(size: 12, weight: .bold))
                Text(unlocked ? job.name : "Lv \(job.unlockLevel)")
                    .font(nFont(12, .heavy))
            }
            .foregroundStyle(selected ? Color.black : (unlocked ? Color.white : Color.white.opacity(0.35)))
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(selected ? Neon.amber : Neon.panel, in: Capsule())
            .overlay(Capsule().strokeBorder(Color.white.opacity(selected ? 0 : 0.1), lineWidth: 1))
        }
        .buttonStyle(PressStyle())
        .disabled(!unlocked)
    }
}
