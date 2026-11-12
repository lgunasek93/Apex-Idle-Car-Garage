import SwiftUI

/// Meets & events: reputation-gated, cooldown-limited mini-games with big payouts.
struct EventsView: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                HStack {
                    Text("Build reputation to host bigger meets. Great turnouts pay cash, rep and parts crates.")
                        .font(nFont(12, .bold)).foregroundStyle(Neon.dim)
                    Spacer(minLength: 0)
                }
                ForEach(GameData.events) { event in
                    EventCard(event: event)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
    }
}

private struct EventCard: View {
    @Environment(GameState.self) private var game
    let event: EventDef

    var body: some View {
        let status = game.eventStatus(event)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(symbol: event.icon, color: event.color, size: 50)
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.name).font(nFont(18, .black)).foregroundStyle(.white)
                    Text(event.kind == .hype ? "Crowd hype · tap game" : "Reaction · drag racing")
                        .font(nFont(11, .heavy)).foregroundStyle(event.color)
                }
                Spacer(minLength: 0)
            }
            Text(event.blurb).font(nFont(12, .bold)).foregroundStyle(Neon.dim)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                Chip(icon: "shippingbox.fill", text: "Up to \(event.maxCrates) crates", color: Neon.amber)
                Chip(icon: "clock.fill", text: Fmt.time(event.cooldown) + " cooldown", color: Neon.cyan)
            }
            footer(status)
        }
        .padding(14)
        .panel(event.color.opacity(0.4), radius: 20)
    }

    @ViewBuilder private func footer(_ status: EventStatus) -> some View {
        switch status {
        case .locked:
            VStack(alignment: .leading, spacing: 5) {
                Label("Needs \(Fmt.num(event.repReq)) reputation", systemImage: "lock.fill")
                    .font(nFont(13, .heavy)).foregroundStyle(Neon.amber)
                NeonBar(value: game.rep / event.repReq, color: Neon.amber, height: 6)
            }
        case .cooldown(let left):
            Text("Next one in " + Fmt.time(left))
                .font(nFont(14, .heavy)).monospacedDigit()
                .foregroundStyle(Neon.dim)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        case .ready:
            Button {
                game.startEvent(event)
            } label: {
                Text(event.kind == .hype ? "HOST THE MEET" : "ENTER TOURNAMENT")
                    .font(nFont(16, .black))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(event.color, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: event.color.opacity(0.6), radius: 8)
            }
            .buttonStyle(PressStyle())
        }
    }
}

// MARK: - Full-screen event

struct EventOverlay: View {
    @Environment(GameState.self) private var game
    let event: EventDef
    @State private var reward: EventReward?

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(red: 0.1, green: 0.05, blue: 0.18), Neon.bg],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            if let reward {
                EventRewardCard(event: event, reward: reward) {
                    game.activeEvent = nil
                }
            } else {
                switch event.kind {
                case .hype:
                    HypeGame(event: event) { perf in finish(perf) }
                case .drag:
                    DragGame(event: event) { perf in finish(perf) }
                }
            }
        }
    }

    private func finish(_ performance: Double) {
        guard reward == nil else { return }
        reward = game.finishEvent(event, performance: performance)
    }
}

private struct EventRewardCard: View {
    let event: EventDef
    let reward: EventReward
    let onClose: () -> Void

    var body: some View {
        let stars = reward.performance >= 0.8 ? 3 : (reward.performance >= 0.45 ? 2 : (reward.performance >= 0.2 ? 1 : 0))
        VStack(spacing: 16) {
            Text(event.name.uppercased()).font(nFont(12, .black)).kerning(2).foregroundStyle(event.color)
            Text(["Rough night", "Decent turnout", "Great meet!", "LEGENDARY!"][stars])
                .font(nFont(30, .black)).foregroundStyle(.white)
            HStack(spacing: 8) {
                ForEach(0..<3, id: \.self) { i in
                    Image(systemName: "star.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(i < stars ? Neon.amber : Color.white.opacity(0.12))
                        .glow(i < stars ? Neon.amber : .clear, radius: 6)
                }
            }
            VStack(spacing: 8) {
                row("dollarsign.circle.fill", "+" + Fmt.cash(reward.cash), Neon.lime)
                row("star.fill", "+" + Fmt.num(reward.rep.rounded()) + " reputation", Neon.amber)
                row("shippingbox.fill", reward.crates == 0 ? "No crates this time" : "+\(reward.crates) parts crate\(reward.crates == 1 ? "" : "s")", Neon.cyan)
            }
            CostButton(title: "Collect", color: event.color, action: onClose)
        }
        .padding(26)
        .frame(maxWidth: 340)
        .panel(event.color.opacity(0.6), radius: 26)
        .padding(20)
    }

    private func row(_ icon: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon).foregroundStyle(color).frame(width: 24)
            Text(text).font(nFont(17, .heavy)).foregroundStyle(.white)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

// MARK: - Hype game (Cars & Coffee, Mega Meet)

/// Tap to build crowd hype. Hold it in the sweet zone; redline it for too long and the cops shut you down.
private struct HypeGame: View {
    @Environment(GameState.self) private var game
    let event: EventDef
    let onFinish: (Double) -> Void

    private static let duration = 20.0
    private static let zoneLow = 0.55
    private static let zoneHigh = 0.86

    @State private var hype = 0.0
    @State private var heat = 0.0
    @State private var score = 0.0
    @State private var timeLeft = HypeGame.duration
    @State private var started = false
    @State private var finished = false
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 18) {
            VStack(spacing: 4) {
                Text(event.name.uppercased()).font(nFont(14, .black)).kerning(2).foregroundStyle(event.color)
                Text(started ? String(format: "%.1fs", max(0, timeLeft)) : "Tap to start")
                    .font(nFont(40, .black)).monospacedDigit().foregroundStyle(.white)
            }
            crowd
            VStack(spacing: 6) {
                HStack {
                    Text("CROWD HYPE").font(nFont(11, .black)).kerning(1.5).foregroundStyle(Neon.dim)
                    Spacer()
                    Text(mood).font(nFont(13, .black)).foregroundStyle(moodColor)
                }
                hypeMeter
            }
            VStack(spacing: 6) {
                HStack {
                    Label("POLICE HEAT", systemImage: "light.beacon.max.fill")
                        .font(nFont(11, .black)).foregroundStyle(heat > 0.5 ? Neon.red : Neon.dim)
                    Spacer()
                }
                NeonBar(value: heat, color: Neon.red, height: 8)
            }
            Spacer(minLength: 0)
            Button {
                tap()
            } label: {
                ZStack {
                    Circle().fill(event.color).frame(width: 170, height: 170)
                        .shadow(color: event.color.opacity(0.7), radius: 18)
                    VStack(spacing: 2) {
                        Image(systemName: "hands.clap.fill").font(.system(size: 40, weight: .bold))
                        Text("HYPE!").font(nFont(24, .black))
                    }
                    .foregroundStyle(.black)
                }
            }
            .buttonStyle(PressStyle())
            Text("Keep the needle in the green. Too rowdy for too long and the cops roll in.")
                .font(nFont(12, .bold)).foregroundStyle(Neon.dim).multilineTextAlignment(.center)
        }
        .padding(24)
        .sensoryFeedback(trigger: taps) { _, _ in
            game.hapticsOn ? .impact(weight: .light) : nil
        }
        .task {
            var last = Date()
            while !Task.isCancelled, !finished {
                try? await Task.sleep(for: .milliseconds(33))
                let t = Date()
                step(min(0.1, t.timeIntervalSince(last)))
                last = t
            }
        }
    }

    private var crowd: some View {
        let lit = Int((hype * 18).rounded())
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 9), spacing: 6) {
            ForEach(0..<18, id: \.self) { i in
                Image(systemName: i % 4 == 3 ? "car.fill" : "person.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(i < lit ? moodColor : Color.white.opacity(0.1))
                    .offset(y: i < lit && taps % 2 == i % 2 ? -3 : 0)
                    .animation(.easeOut(duration: 0.12), value: taps)
            }
        }
        .padding(14)
        .panel()
    }

    private var hypeMeter: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Rectangle()
                    .fill(Neon.lime.opacity(0.25))
                    .frame(width: w * (Self.zoneHigh - Self.zoneLow))
                    .offset(x: w * Self.zoneLow)
                Rectangle()
                    .fill(Neon.red.opacity(0.3))
                    .frame(width: w * (1 - Self.zoneHigh))
                    .offset(x: w * Self.zoneHigh)
                Capsule()
                    .fill(.white)
                    .frame(width: 6, height: 34)
                    .shadow(color: moodColor, radius: 6)
                    .offset(x: max(0, w * hype - 3))
            }
            .clipShape(Capsule())
        }
        .frame(height: 26)
    }

    private var mood: String {
        if hype > Self.zoneHigh { return "TOO ROWDY!" }
        if hype >= Self.zoneLow { return "HYPED" }
        if hype > 0.25 { return "Warming up" }
        return "Dead quiet"
    }

    private var moodColor: Color {
        if hype > Self.zoneHigh { return Neon.red }
        if hype >= Self.zoneLow { return Neon.lime }
        return Neon.amber
    }

    private func tap() {
        guard !finished else { return }
        started = true
        taps += 1
        hype = min(1, hype + 0.05)
    }

    private func step(_ dt: Double) {
        guard started, !finished else { return }
        hype = max(0, hype - 0.2 * dt)
        if hype > Self.zoneHigh {
            score += 0.5 * dt
            heat = min(1, heat + dt / 2.5)
        } else {
            score += (hype >= Self.zoneLow ? 1 : 0.6 * hype / Self.zoneLow) * dt
            heat = max(0, heat - dt / 4)
        }
        timeLeft -= dt
        if heat >= 1 {
            finished = true
            onFinish(score / Self.duration * 0.5)
        } else if timeLeft <= 0 {
            finished = true
            onFinish(score / Self.duration)
        }
    }
}

// MARK: - Drag tournament

/// Three knockout rounds. Launch as soon as the tree goes green; go early and you red-light.
private struct DragGame: View {
    @Environment(GameState.self) private var game
    let event: EventDef
    let onFinish: (Double) -> Void

    private enum Phase { case ready, staging, green, done }

    private static let rivals: [(name: String, car: String, range: ClosedRange<Double>)] = [
        ("Lowside Larry", "Sedona Hauler", 0.50...0.65),
        ("Nitrous Nina", "Brutus 427", 0.40...0.50),
        ("The Ghost", "Apex Chimera XR", 0.33...0.40),
    ]

    @State private var phase: Phase = .ready
    @State private var round = 0
    @State private var wins = 0
    @State private var ambers = 0
    @State private var redLight = false
    @State private var wentGreen = false
    @State private var greenAt = Date()
    @State private var sequence: Task<Void, Never>?
    @State private var headline = ""
    @State private var detail = ""
    @State private var lastWin = false
    @State private var pressed = false

    var body: some View {
        let rival = Self.rivals[round]
        VStack(spacing: 16) {
            VStack(spacing: 4) {
                Text(event.name.uppercased()).font(nFont(14, .black)).kerning(2).foregroundStyle(event.color)
                Text("Round \(round + 1) of \(Self.rivals.count)").font(nFont(28, .black)).foregroundStyle(.white)
                Text("vs \(rival.name) · \(rival.car)").font(nFont(14, .heavy)).foregroundStyle(Neon.dim)
            }
            tree
            GameCarView(car: game.activeCar)
                .frame(height: 84)
                .offset(x: phase == .done && lastWin ? 60 : 0)
                .animation(.easeIn(duration: 0.5), value: phase == .done)
            VStack(spacing: 4) {
                Text(headline.isEmpty ? " " : headline)
                    .font(nFont(24, .black))
                    .foregroundStyle(phase == .done ? (lastWin ? Neon.lime : Neon.red) : .white)
                Text(detail.isEmpty ? " " : detail).font(nFont(13, .bold)).foregroundStyle(Neon.dim)
                    .multilineTextAlignment(.center)
            }
            .frame(minHeight: 60)
            Spacer(minLength: 0)
            launchPad
            Text("Wait for green. Car upgrades shave your launch time.")
                .font(nFont(12, .bold)).foregroundStyle(Neon.dim)
        }
        .padding(24)
        .onDisappear { sequence?.cancel() }
        .sensoryFeedback(trigger: phase == .green) { _, isGreen in
            isGreen && game.hapticsOn ? .impact(weight: .heavy) : nil
        }
    }

    private var tree: some View {
        VStack(spacing: 10) {
            ForEach(1...3, id: \.self) { i in
                light(on: ambers >= i, color: Neon.amber)
            }
            light(on: wentGreen, color: Neon.lime)
            light(on: redLight, color: Neon.red)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 22)
        .background(Color.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Color.white.opacity(0.12), lineWidth: 1))
    }

    private func light(on: Bool, color: Color) -> some View {
        HStack(spacing: 30) {
            bulb(on: on, color: color)
            bulb(on: on, color: color)
        }
    }

    private func bulb(on: Bool, color: Color) -> some View {
        Circle()
            .fill(on ? color : color.opacity(0.12))
            .frame(width: 34, height: 34)
            .glow(on ? color : .clear, radius: 8)
    }

    private var launchPad: some View {
        let title: String = switch phase {
        case .ready: "STAGE"
        case .staging, .green: "LAUNCH!"
        case .done: lastWin && round + 1 < Self.rivals.count ? "NEXT ROUND" : "FINISH"
        }
        let color = phase == .ready || phase == .done ? Neon.cyan : event.color
        return Text(title)
            .font(nFont(26, .black))
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 30)
            .background(color, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: color.opacity(0.6), radius: 12)
            .scaleEffect(pressed ? 0.96 : 1)
            .contentShape(Rectangle())
            // Fires on touch-down (not release) so reaction times are honest.
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        guard !pressed else { return }
                        pressed = true
                        pad()
                    }
                    .onEnded { _ in pressed = false }
            )
    }

    private func pad() {
        switch phase {
        case .ready:
            stage()
        case .staging:
            sequence?.cancel()
            redLight = true
            resolve(reaction: nil, jumped: true)
        case .green:
            sequence?.cancel()
            resolve(reaction: Date().timeIntervalSince(greenAt), jumped: false)
        case .done:
            if lastWin, round + 1 < Self.rivals.count {
                round += 1
                phase = .ready
                ambers = 0
                redLight = false
                wentGreen = false
                headline = ""
                detail = ""
            } else {
                onFinish(Double(wins) / Double(Self.rivals.count))
            }
        }
    }

    private func stage() {
        phase = .staging
        ambers = 0
        redLight = false
        wentGreen = false
        headline = "Staging…"
        detail = ""
        sequence = Task {
            try? await Task.sleep(for: .seconds(Double.random(in: 0.8...1.8)))
            for i in 1...3 {
                if Task.isCancelled { return }
                ambers = i
                try? await Task.sleep(for: .seconds(0.45))
            }
            try? await Task.sleep(for: .seconds(Double.random(in: 0.15...1.0)))
            if Task.isCancelled { return }
            greenAt = Date()
            wentGreen = true
            phase = .green
            headline = "GO!"
            try? await Task.sleep(for: .seconds(1.5))
            if Task.isCancelled { return }
            if phase == .green { resolve(reaction: nil, jumped: false) }
        }
    }

    private func resolve(reaction: Double?, jumped: Bool) {
        let rival = Self.rivals[round]
        let rivalTime = Double.random(in: rival.range)
        let car = game.activeCar
        let edge = min(0.08, Double(game.totalPartLevels(car.id)) * 0.002 + Double(car.tier.rawValue) * 0.006)
        phase = .done
        if jumped {
            lastWin = false
            headline = "RED LIGHT!"
            detail = "You jumped the start. \(rival.name) takes the win."
        } else if let reaction {
            let mine = max(0.05, reaction - edge)
            lastWin = mine < rivalTime
            headline = lastWin ? "YOU WIN!" : "TOO SLOW"
            detail = String(format: "Your launch %.3fs · %@ %.3fs", mine, rival.name, rivalTime)
        } else {
            lastWin = false
            headline = "ASLEEP AT THE TREE"
            detail = "\(rival.name) was gone before you moved."
        }
        if lastWin { wins += 1 }
    }
}
