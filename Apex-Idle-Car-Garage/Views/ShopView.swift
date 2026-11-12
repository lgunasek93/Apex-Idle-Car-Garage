import SwiftUI

/// Upgrades: hire crew, buy shop equipment, and fit parts to the car in the bay.
struct ShopView: View {
    @Environment(GameState.self) private var game
    @State private var section = 0
    @State private var qty = 0

    var body: some View {
        VStack(spacing: 10) {
            SegmentBar(items: ["Crew", "Equipment", "Car Parts"], selection: $section)
            ScrollView {
                LazyVStack(spacing: 10) {
                    switch section {
                    case 0: crew
                    case 1: equipment
                    default: parts
                    }
                }
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
        }
        .padding(.horizontal, 14)
    }

    // MARK: Crew

    @ViewBuilder private var crew: some View {
        HStack {
            Text("Crew earns cash every second, even while you're away.")
                .font(nFont(12, .bold))
                .foregroundStyle(Neon.dim)
            Spacer()
            SegmentBar(items: BuyQty.allCases.map(\.label), selection: $qty, color: Neon.lime)
                .frame(width: 150)
        }
        ForEach(GameData.mechanics) { m in
            MechanicRow(mech: m, mode: BuyQty(rawValue: qty) ?? .one)
        }
    }

    // MARK: Equipment

    @ViewBuilder private var equipment: some View {
        ForEach(GameData.equipment) { e in
            EquipmentRow(equip: e)
        }
    }

    // MARK: Parts

    @ViewBuilder private var parts: some View {
        let car = game.activeCar
        HStack(spacing: 12) {
            GameCarView(car: car).frame(width: 130)
            VStack(alignment: .leading, spacing: 4) {
                Text(car.name).font(nFont(16, .black)).foregroundStyle(.white)
                Text("Parts bonus " + Fmt.mult(game.carPartBonus(car.id)) + " tap value")
                    .font(nFont(12, .bold)).foregroundStyle(Neon.lime)
                Text("Swap cars in the Showroom").font(nFont(11, .bold)).foregroundStyle(Neon.dim)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .panel(car.tier.color.opacity(0.4))
        ForEach(PartCategory.allCases) { cat in
            PartRow(car: car, cat: cat)
        }
    }
}

private struct MechanicRow: View {
    @Environment(GameState.self) private var game
    let mech: MechanicDef
    let mode: BuyQty

    var body: some View {
        let count = game.mechCount(mech)
        let n = game.resolvedQty(mech, mode)
        let cost = game.mechCost(mech, qty: n)
        HStack(spacing: 12) {
            IconBadge(symbol: mech.icon, color: Neon.cyan)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(mech.name).font(nFont(15, .heavy)).foregroundStyle(.white)
                    Text("\(count)").font(nFont(13, .black)).foregroundStyle(Neon.cyan)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Text("+" + Fmt.cash(game.mechUnitIncome(mech)) + "/s each")
                    .font(nFont(12, .bold)).foregroundStyle(Neon.lime)
                if let next = game.nextMilestone(count) {
                    Text("×2 output at \(next) owned")
                        .font(nFont(10, .bold)).foregroundStyle(Neon.dim)
                }
            }
            Spacer(minLength: 4)
            CostButton(title: "Hire ×\(n)", cost: Fmt.cash(cost), enabled: game.cash >= cost) {
                game.buyMechanic(mech, qty: n)
            }
        }
        .padding(12)
        .panel()
    }
}

private struct EquipmentRow: View {
    @Environment(GameState.self) private var game
    let equip: EquipmentDef

    var body: some View {
        let level = game.equipLevel(equip.id)
        let maxed = level >= equip.maxLevel
        let cost = game.equipCost(equip)
        HStack(spacing: 12) {
            IconBadge(symbol: equip.icon, color: Neon.purple)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(title(level)).font(nFont(15, .heavy)).foregroundStyle(.white)
                    Text("Lv \(level)/\(equip.maxLevel)").font(nFont(11, .black)).foregroundStyle(Neon.purple)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                Text(equip.blurb)
                    .font(nFont(11, .bold)).foregroundStyle(Neon.dim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 4)
            if maxed {
                Text("MAX").font(nFont(13, .black)).foregroundStyle(Neon.amber).frame(minWidth: 86)
            } else {
                CostButton(title: level == 0 ? "Buy" : "Upgrade", cost: Fmt.cash(cost),
                           color: Neon.purple, enabled: game.cash >= cost) {
                    game.buyEquipment(equip)
                }
            }
        }
        .padding(12)
        .panel()
    }

    private func title(_ level: Int) -> String {
        equip.id == .roof && level == 0 ? "Fix the Leaky Roof" : equip.name
    }
}

private struct PartRow: View {
    @Environment(GameState.self) private var game
    let car: CarDef
    let cat: PartCategory

    var body: some View {
        let level = game.partLevel(car.id, cat)
        let maxed = level >= GameState.maxPartLevel
        let cost = game.partCost(car, cat)
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                IconBadge(symbol: cat.icon, color: Neon.pink)
                VStack(alignment: .leading, spacing: 5) {
                    Text(cat.name).font(nFont(15, .heavy)).foregroundStyle(.white)
                    HStack(spacing: 3) {
                        ForEach(0..<GameState.maxPartLevel, id: \.self) { i in
                            Capsule()
                                .fill(i < level ? Neon.pink : Color.white.opacity(0.1))
                                .frame(height: 5)
                        }
                    }
                    .frame(maxWidth: 130)
                }
                Spacer(minLength: 4)
                if maxed {
                    Text("MAX").font(nFont(13, .black)).foregroundStyle(Neon.amber).frame(minWidth: 86)
                } else {
                    CostButton(title: "Upgrade", cost: Fmt.cash(cost), color: Neon.pink,
                               enabled: game.cash >= cost) {
                        game.buyPart(cat)
                    }
                }
            }
            if !maxed, let rarity = game.bestSalvage(cat) {
                Button {
                    game.installSalvage(cat)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "shippingbox.fill")
                        Text("Fit salvaged \(rarity.name) \(cat.salvageName) · +\(rarity.levels) lv free")
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .font(nFont(12, .heavy))
                    .foregroundStyle(rarity.color)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(rarity.color.opacity(0.13), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .strokeBorder(rarity.color.opacity(0.5), lineWidth: 1)
                    )
                }
                .buttonStyle(PressStyle())
            }
        }
        .padding(12)
        .panel()
    }
}
