import SwiftUI

/// Dyno tuning mini-game: lock a sweeping needle inside the sweet spot three times
/// (air-fuel ratio, boost, ignition timing) for a temporary income multiplier.
struct DynoView: View {
    @Environment(GameState.self) private var game

    private struct Round {
        let title: String
        let unit: String
        let low: Double
        let high: Double
        let speed: Double
        let lowLabel: String
        let highLabel: String
    }

    private static let rounds = [
        Round(title: "Air-Fuel Ratio", unit: "AFR", low: 10, high: 16, speed: 0.6, lowLabel: "RICH", highLabel: "LEAN"),
        Round(title: "Boost Pressure", unit: "PSI", low: 0, high: 30, speed: 0.85, lowLabel: "LOW", highLabel: "OVERBOOST"),
        Round(title: "Ignition Timing", unit: "°BTDC", low: 5, high: 35, speed: 1.15, lowLabel: "RETARD", highLabel: "KNOCK"),
    ]
    private static let perfectHalf = 0.03
    private static let goodHalf = 0.09

    private enum Phase { case idle, running, result }

    @State private var phase: Phase = .idle
    @State private var round = 0
    @State private var hits: [TuneHit] = []
    @State private var roundStart = Date()
    @State private var target = 0.6
    @State private var lockedPos: Double?
    @State private var lastHit: TuneHit?
    @State private var resultMult = 1.0
    @State private var resultDuration = 0.0

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                rollers
                if !game.dynoUnlocked {
                    lockedCard
                } else {
                    switch phase {
                    case .idle: idleCard
                    case .running: tuneCard
                    case .result: resultCard
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
        .sensoryFeedback(trigger: hits.count) { _, _ in
            game.hapticsOn ? .impact(weight: .medium) : nil
        }
    }

    // MARK: Cards

    private var rollers: some View {
        ZStack(alignment: .bottom) {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(LinearGradient(colors: [Color(red: 0.1, green: 0.06, blue: 0.18), Neon.bg],
                                     startPoint: .top, endPoint: .bottom))
            HStack(spacing: 60) {
                roller
                roller
            }
            .padding(.bottom, 10)
            GameCarView(car: game.activeCar)
                .frame(height: 96)
                .padding(.bottom, 16)
        }
        .frame(height: 150)
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Neon.pink.opacity(0.35), lineWidth: 1)
        )
        .overlay(alignment: .topLeading) {
            Text("DYNO CELL")
                .font(nFont(12, .black)).kerning(2)
                .foregroundStyle(Neon.pink).glow(Neon.pink, radius: 4)
                .padding(12)
        }
    }

    private var roller: some View {
        Capsule()
            .fill(LinearGradient(colors: [Color(white: 0.4), Color(white: 0.12)], startPoint: .top, endPoint: .bottom))
            .frame(width: 70, height: 12)
    }

    private var lockedCard: some View {
        let def = GameData.equip(.dyno)
        let cost = game.equipCost(def)
        return VStack(spacing: 12) {
            Image(systemName: "lock.fill").font(.system(size: 30, weight: .bold)).foregroundStyle(Neon.dim)
            Text("No dyno yet").font(nFont(20, .black)).foregroundStyle(.white)
            Text("Bolt a Dyno Tuner into the shop to tune your car for a temporary income boost.")
                .font(nFont(13, .bold)).foregroundStyle(Neon.dim).multilineTextAlignment(.center)
            CostButton(title: "Buy Dyno Tuner", cost: Fmt.cash(cost), color: Neon.pink,
                       enabled: game.cash >= cost) {
                game.buyEquipment(def)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .panel()
    }

    private var idleCard: some View {
        VStack(spacing: 14) {
            if game.dynoActive {
                VStack(spacing: 4) {
                    Text("TUNE ACTIVE").font(nFont(12, .black)).kerning(2).foregroundStyle(Neon.pink)
                    Text(Fmt.mult(game.dynoBoostMult) + " income")
                        .font(nFont(34, .black)).foregroundStyle(Neon.lime).glow(Neon.lime, radius: 6)
                    Text(Fmt.time(game.dynoBoostEnd.timeIntervalSince(game.now)) + " remaining")
                        .font(nFont(14, .heavy)).foregroundStyle(.white).monospacedDigit()
                }
            } else {
                VStack(spacing: 4) {
                    Text("NO ACTIVE TUNE").font(nFont(12, .black)).kerning(2).foregroundStyle(Neon.dim)
                    Text("Stock map").font(nFont(28, .black)).foregroundStyle(.white)
                }
            }
            Text("Three pulls: air-fuel, boost, timing. Lock the needle in the green zone — dead centre is a PERFECT. Better hits mean a bigger, longer boost to all income.")
                .font(nFont(12, .bold)).foregroundStyle(Neon.dim).multilineTextAlignment(.center)

            let wait = game.dynoCooldownEnd.timeIntervalSince(game.now)
            Button {
                start()
            } label: {
                Text(wait > 0 ? "Dyno cooling · " + Fmt.time(wait) : (game.dynoActive ? "RE-TUNE" : "START TUNE"))
                    .font(nFont(18, .black))
                    .foregroundStyle(wait > 0 ? Color.white.opacity(0.4) : Color.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(wait > 0 ? Color.white.opacity(0.08) : Neon.pink,
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .shadow(color: wait > 0 ? .clear : Neon.pink.opacity(0.6), radius: 8)
            }
            .buttonStyle(PressStyle())
            .disabled(wait > 0)
        }
        .padding(18)
        .panel()
    }

    private var tuneCard: some View {
        let r = Self.rounds[round]
        return VStack(spacing: 14) {
            HStack {
                Text("PULL \(round + 1)/\(Self.rounds.count)").font(nFont(12, .black)).kerning(2).foregroundStyle(Neon.pink)
                Spacer()
                HStack(spacing: 5) {
                    ForEach(0..<Self.rounds.count, id: \.self) { i in
                        Circle().fill(i < hits.count ? color(hits[i]) : Color.white.opacity(0.12)).frame(width: 10, height: 10)
                    }
                }
            }
            Text(r.title).font(nFont(24, .black)).foregroundStyle(.white)

            TimelineView(.animation(paused: lockedPos != nil)) { timeline in
                let pos = lockedPos ?? needle(at: timeline.date, speed: r.speed)
                VStack(spacing: 10) {
                    Text(String(format: "%.1f ", r.low + pos * (r.high - r.low)) + r.unit)
                        .font(nFont(30, .black)).monospacedDigit()
                        .foregroundStyle(Neon.cyan).glow(Neon.cyan, radius: 5)
                    gauge(pos: pos)
                    HStack {
                        Text(r.lowLabel)
                        Spacer()
                        Text(r.highLabel)
                    }
                    .font(nFont(10, .black)).foregroundStyle(Neon.dim)
                }
            }

            Text(feedback).font(nFont(18, .black)).foregroundStyle(lastHit.map(color) ?? .clear)
                .frame(height: 24)

            Button {
                lock()
            } label: {
                Text("LOCK IT IN")
                    .font(nFont(20, .black))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 18)
                    .background(Neon.lime, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: Neon.lime.opacity(0.6), radius: 8)
            }
            .buttonStyle(PressStyle())
            .disabled(lockedPos != nil)
        }
        .padding(18)
        .panel(Neon.pink.opacity(0.4))
    }

    private var resultCard: some View {
        VStack(spacing: 12) {
            Text("TUNE COMPLETE").font(nFont(12, .black)).kerning(2).foregroundStyle(Neon.pink)
            Text(Fmt.mult(resultMult)).font(nFont(52, .black)).foregroundStyle(Neon.lime).glow(Neon.lime, radius: 8)
            Text("all income for " + Fmt.time(resultDuration))
                .font(nFont(15, .heavy)).foregroundStyle(.white)
            HStack(spacing: 8) {
                ForEach(hits.indices, id: \.self) { i in
                    VStack(spacing: 2) {
                        Text(Self.rounds[i].unit).font(nFont(10, .black)).foregroundStyle(Neon.dim)
                        Text(label(hits[i])).font(nFont(13, .black)).foregroundStyle(color(hits[i]))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(color(hits[i]).opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            CostButton(title: "Back to the shop", color: Neon.cyan) {
                phase = .idle
            }
        }
        .frame(maxWidth: .infinity)
        .padding(18)
        .panel(Neon.lime.opacity(0.4))
    }

    // MARK: Gauge

    private func gauge(pos: Double) -> some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.08))
                Capsule()
                    .fill(Neon.lime.opacity(0.28))
                    .frame(width: w * Self.goodHalf * 2)
                    .offset(x: w * (target - Self.goodHalf))
                Capsule()
                    .fill(Neon.lime)
                    .frame(width: w * Self.perfectHalf * 2)
                    .offset(x: w * (target - Self.perfectHalf))
                    .shadow(color: Neon.lime, radius: 6)
                Capsule()
                    .fill(.white)
                    .frame(width: 5, height: 44)
                    .shadow(color: Neon.pink, radius: 6)
                    .offset(x: w * pos - 2.5)
            }
            .frame(height: 26)
            .frame(maxHeight: .infinity)
        }
        .frame(height: 46)
    }

    // MARK: Logic

    private func needle(at date: Date, speed: Double) -> Double {
        let t = (date.timeIntervalSince(roundStart) * speed).truncatingRemainder(dividingBy: 2)
        return t < 1 ? t : 2 - t
    }

    private func start() {
        guard game.dynoReady else { return }
        hits = []
        round = 0
        lastHit = nil
        beginRound()
        phase = .running
    }

    private func beginRound() {
        target = Double.random(in: 0.22...0.78)
        lockedPos = nil
        roundStart = Date()
    }

    private func lock() {
        guard lockedPos == nil else { return }
        let pos = needle(at: Date(), speed: Self.rounds[round].speed)
        let miss = abs(pos - target)
        let hit: TuneHit = miss <= Self.perfectHalf ? .perfect : (miss <= Self.goodHalf ? .good : .miss)
        lockedPos = pos
        lastHit = hit
        hits.append(hit)
        Task {
            try? await Task.sleep(for: .seconds(0.8))
            lastHit = nil
            if round + 1 < Self.rounds.count {
                round += 1
                beginRound()
            } else {
                let result = game.applyTune(hits)
                resultMult = result.mult
                resultDuration = result.duration
                phase = .result
            }
        }
    }

    private var feedback: String { lastHit.map(label) ?? " " }

    private func label(_ hit: TuneHit) -> String {
        switch hit {
        case .perfect: "PERFECT!"
        case .good: "GOOD"
        case .miss: "OFF THE MARK"
        }
    }

    private func color(_ hit: TuneHit) -> Color {
        switch hit {
        case .perfect: Neon.lime
        case .good: Neon.amber
        case .miss: Neon.red
        }
    }
}
