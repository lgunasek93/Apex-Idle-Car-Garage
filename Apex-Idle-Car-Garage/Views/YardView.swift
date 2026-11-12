import SwiftUI

/// Scrap yard: send runners to salvage yards, open the crates they bring back.
struct YardView: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 10) {
                runners
                if !game.crates.isEmpty { cratesRow }
                if !game.trips.isEmpty {
                    SectionTitle(text: "Runners out", color: Neon.cyan)
                    ForEach(game.trips) { trip in
                        TripRow(trip: trip)
                    }
                }
                SectionTitle(text: "Salvage yards", color: Neon.amber)
                ForEach(GameData.yards) { yard in
                    YardCard(yard: yard)
                }
                SectionTitle(text: "Salvaged parts", color: Neon.purple)
                inventory
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
    }

    private var runners: some View {
        HStack(spacing: 12) {
            IconBadge(symbol: "figure.run", color: Neon.cyan)
            VStack(alignment: .leading, spacing: 2) {
                Text("Runners").font(nFont(15, .heavy)).foregroundStyle(.white)
                Text("\(game.freeRunners) free of \(game.runnerSlots)")
                    .font(nFont(12, .bold)).foregroundStyle(game.freeRunners > 0 ? Neon.lime : Neon.dim)
            }
            Spacer()
            if let cost = game.runnerSlotCost {
                CostButton(title: "Hire runner", cost: Fmt.cash(cost), color: Neon.cyan,
                           enabled: game.cash >= cost) {
                    game.buyRunnerSlot()
                }
            } else {
                Text("FULL CREW").font(nFont(12, .black)).foregroundStyle(Neon.amber)
            }
        }
        .padding(12)
        .panel()
    }

    private var cratesRow: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "Crates to open (\(game.crates.count))", color: Neon.lime)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(game.crates) { crate in
                        Button {
                            game.openCrate(crate)
                        } label: {
                            VStack(spacing: 6) {
                                Image(systemName: "shippingbox.fill")
                                    .font(.system(size: 30, weight: .bold))
                                    .foregroundStyle(Neon.amber)
                                    .glow(Neon.amber, radius: 5)
                                Text(GameData.yard(crate.yardID).name)
                                    .font(nFont(10, .heavy)).foregroundStyle(.white).lineLimit(1)
                                Text("TAP TO OPEN").font(nFont(9, .black)).foregroundStyle(Neon.lime)
                            }
                            .frame(width: 104, height: 96)
                            .panel(Neon.amber.opacity(0.5))
                        }
                        .buttonStyle(PressStyle())
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    @ViewBuilder private var inventory: some View {
        if game.salvageTotal == 0 {
            Text("Nothing yet. Open crates to find parts you can fit for free in Upgrades → Car Parts.")
                .font(nFont(12, .bold)).foregroundStyle(Neon.dim)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .panel()
        } else {
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
                ForEach(PartCategory.allCases) { cat in
                    ForEach(Rarity.allCases.reversed(), id: \.rawValue) { rarity in
                        let count = game.salvageCount(cat, rarity)
                        if count > 0 {
                            HStack(spacing: 8) {
                                IconBadge(symbol: cat.icon, color: rarity.color, size: 34)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(cat.salvageName).font(nFont(11, .heavy)).foregroundStyle(.white)
                                        .lineLimit(1).minimumScaleFactor(0.7)
                                    Text("\(rarity.name) · +\(rarity.levels) lv").font(nFont(10, .bold)).foregroundStyle(rarity.color)
                                }
                                Spacer(minLength: 0)
                                Text("×\(count)").font(nFont(13, .black)).foregroundStyle(.white)
                            }
                            .padding(8)
                            .panel(rarity.color.opacity(0.35), radius: 12)
                        }
                    }
                }
            }
        }
    }
}

private struct TripRow: View {
    @Environment(GameState.self) private var game
    let trip: RunnerTrip

    var body: some View {
        let total = max(1, trip.end.timeIntervalSince(trip.start))
        let left = max(0, trip.end.timeIntervalSince(game.now))
        HStack(spacing: 12) {
            Image(systemName: "figure.run").font(.system(size: 18, weight: .bold)).foregroundStyle(Neon.cyan)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(GameData.yard(trip.yardID).name).font(nFont(13, .heavy)).foregroundStyle(.white)
                    Spacer()
                    Text(Fmt.time(left)).font(nFont(13, .black)).monospacedDigit().foregroundStyle(Neon.cyan)
                }
                NeonBar(value: 1 - left / total, color: Neon.cyan, height: 6)
            }
        }
        .padding(12)
        .panel()
    }
}

private struct YardCard: View {
    @Environment(GameState.self) private var game
    let yard: YardDef

    var body: some View {
        let unlocked = game.level >= yard.unlockLevel
        let fee = game.yardFee(yard)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(symbol: unlocked ? "shippingbox.fill" : "lock.fill", color: unlocked ? Neon.amber : Neon.dim)
                VStack(alignment: .leading, spacing: 2) {
                    Text(yard.name).font(nFont(15, .heavy)).foregroundStyle(.white)
                    Text(unlocked ? yard.blurb : "Unlocks at level \(yard.unlockLevel)")
                        .font(nFont(11, .bold)).foregroundStyle(Neon.dim)
                    Label(Fmt.time(yard.duration) + " round trip", systemImage: "clock.fill")
                        .font(nFont(11, .heavy)).foregroundStyle(Neon.cyan)
                }
                Spacer(minLength: 4)
                CostButton(title: game.freeRunners > 0 ? "Send runner" : "No runners", cost: Fmt.cash(fee),
                           color: Neon.amber, enabled: game.canSend(yard)) {
                    game.sendRunner(yard)
                }
            }
            oddsBar
        }
        .padding(12)
        .panel()
        .opacity(unlocked ? 1 : 0.55)
    }

    private var oddsBar: some View {
        let odds = game.yardOdds(yard)
        return VStack(spacing: 5) {
            GeometryReader { geo in
                HStack(spacing: 2) {
                    ForEach(Rarity.allCases, id: \.rawValue) { rarity in
                        if odds[rarity.rawValue] > 0 {
                            Rectangle()
                                .fill(rarity.color)
                                .frame(width: max(3, (geo.size.width - 6) * odds[rarity.rawValue]))
                        }
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 6)
            HStack(spacing: 10) {
                ForEach(Rarity.allCases, id: \.rawValue) { rarity in
                    if odds[rarity.rawValue] > 0 {
                        Text("\(rarity.name) \(Int((odds[rarity.rawValue] * 100).rounded()))%")
                            .font(nFont(10, .heavy)).foregroundStyle(rarity.color)
                    }
                }
                Spacer(minLength: 0)
            }
        }
    }
}

/// Full-screen reveal shown after opening a crate.
struct CrateRevealOverlay: View {
    @Environment(GameState.self) private var game
    let reward: CrateReward
    @State private var shown = false

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(reward.yardName.uppercased()).font(nFont(11, .black)).kerning(2).foregroundStyle(Neon.dim)
                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [reward.rarity.color.opacity(0.5), .clear],
                                             center: .center, startRadius: 4, endRadius: 100))
                        .frame(width: 200, height: 200)
                    Image(systemName: reward.part.icon)
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(reward.rarity.color)
                        .glow(reward.rarity.color, radius: 10)
                }
                Text(reward.rarity.name.uppercased())
                    .font(nFont(16, .black)).kerning(3)
                    .foregroundStyle(reward.rarity.color).glow(reward.rarity.color, radius: 5)
                Text(reward.part.salvageName).font(nFont(26, .black)).foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                Text("Fits any car for +\(reward.rarity.levels) free \(reward.part.name) level\(reward.rarity.levels == 1 ? "" : "s")")
                    .font(nFont(13, .bold)).foregroundStyle(Neon.dim).multilineTextAlignment(.center)
                Text("+" + Fmt.cash(reward.cash) + " scrap value")
                    .font(nFont(16, .black)).foregroundStyle(Neon.lime)
                CostButton(title: "Stash it", color: reward.rarity.color) {
                    game.crateReveal = nil
                }
                .padding(.top, 6)
            }
            .padding(26)
            .frame(maxWidth: 330)
            .panel(reward.rarity.color.opacity(0.6), radius: 26)
            .scaleEffect(shown ? 1 : 0.6)
            .opacity(shown ? 1 : 0)
        }
        .onAppear {
            withAnimation(.spring(duration: 0.4, bounce: 0.45)) { shown = true }
        }
        .sensoryFeedback(.success, trigger: shown)
    }
}
