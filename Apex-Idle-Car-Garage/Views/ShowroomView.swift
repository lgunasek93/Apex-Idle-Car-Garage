import SwiftUI

/// Virtual showroom: buy cars, pick which one sits in the bay, earn exhibition income.
struct ShowroomView: View {
    @Environment(GameState.self) private var game

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 12) {
                summary
                ForEach(GameData.cars) { car in
                    CarCard(car: car)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
        .scrollIndicators(.hidden)
    }

    private var summary: some View {
        HStack(spacing: 10) {
            stat("Exhibition", "+" + Fmt.cash(game.exhibitionIncome) + "/s", Neon.lime)
            stat("Collection", Fmt.mult(game.collectionMult) + " income", Neon.pink)
            stat("Cars", "\(game.ownedCars.count)/\(GameData.cars.count)", Neon.cyan)
        }
    }

    private func stat(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title.uppercased()).font(nFont(10, .black)).kerning(1).foregroundStyle(Neon.dim)
            Text(value).font(nFont(14, .black)).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .panel()
    }
}

private struct CarCard: View {
    @Environment(GameState.self) private var game
    let car: CarDef

    var body: some View {
        let owned = game.owns(car)
        VStack(alignment: .leading, spacing: 10) {
            header(owned)
            stage(owned)
            VStack(alignment: .leading, spacing: 2) {
                Text(car.name).font(nFont(19, .black)).foregroundStyle(.white)
                Text(car.tagline).font(nFont(12, .bold)).foregroundStyle(Neon.dim)
            }
            HStack(spacing: 8) {
                Chip(icon: "dollarsign.circle.fill",
                     text: Fmt.cash(owned ? game.carExhibition(car) : car.exhibition * game.globalMult) + "/s",
                     color: Neon.lime)
                Chip(icon: "hand.tap.fill", text: Fmt.mult(car.tapMult) + " tap", color: Neon.amber)
                Chip(icon: "sparkles", text: "+\(Int(car.tier.collectionBonus * 100))% all", color: Neon.pink)
            }
            action(owned)
        }
        .padding(14)
        .panel(car.tier.color.opacity(owned ? 0.55 : 0.2), radius: 20)
    }

    private func header(_ owned: Bool) -> some View {
        HStack {
            Text("\(car.tier.rarity.uppercased()) · \(car.tier.name.uppercased())")
                .font(nFont(10, .black))
                .kerning(1)
                .foregroundStyle(car.tier.color)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(car.tier.color.opacity(0.14), in: Capsule())
            Spacer()
            if owned {
                Text("Value " + Fmt.cash(game.carValue(car)))
                    .font(nFont(12, .heavy)).foregroundStyle(Neon.dim)
            }
        }
    }

    private func stage(_ owned: Bool) -> some View {
        ZStack {
            Ellipse()
                .fill(RadialGradient(colors: [car.glow.opacity(owned ? 0.28 : 0.08), .clear],
                                     center: .center, startRadius: 4, endRadius: 150))
                .frame(height: 110)
            GameCarView(car: car)
                .frame(height: 92)
                .saturation(owned ? 1 : 0.15)
                .opacity(owned ? 1 : 0.5)
            if !owned {
                Image(systemName: "lock.fill")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
                    .shadow(color: .black, radius: 6)
            }
        }
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder private func action(_ owned: Bool) -> some View {
        if owned {
            let active = game.activeCarID == car.id
            Button {
                game.setActiveCar(car)
            } label: {
                Label(active ? "In the bay" : "Roll into the bay",
                      systemImage: active ? "checkmark.seal.fill" : "wrench.and.screwdriver.fill")
                    .font(nFont(14, .heavy))
                    .foregroundStyle(active ? car.tier.color : Color.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                    .background(active ? car.tier.color.opacity(0.14) : car.tier.color,
                                in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            .buttonStyle(PressStyle())
            .disabled(active)
        } else {
            let repOK = game.rep >= car.repReq
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Label("\(Fmt.num(car.repReq)) rep needed", systemImage: repOK ? "checkmark.circle.fill" : "star.fill")
                        .font(nFont(12, .heavy))
                        .foregroundStyle(repOK ? Neon.lime : Neon.amber)
                    if !repOK {
                        NeonBar(value: game.rep / max(1, car.repReq), color: Neon.amber, height: 5)
                            .frame(width: 120)
                    }
                }
                Spacer()
                CostButton(title: "Buy", cost: Fmt.cash(car.price), color: car.tier.color,
                           enabled: game.canBuy(car)) {
                    game.buyCar(car)
                }
            }
        }
    }
}
