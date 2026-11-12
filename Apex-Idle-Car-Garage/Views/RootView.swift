import SwiftUI

enum AppTab: Int, CaseIterable {
    case garage, shop, showroom, dyno, yard, meets

    var title: String { ["Garage", "Upgrades", "Showroom", "Dyno", "Scrap", "Meets"][rawValue] }
    var icon: String {
        ["wrench.and.screwdriver.fill", "arrow.up.circle.fill", "car.2.fill",
         "gauge.with.dots.needle.67percent", "shippingbox.fill", "flag.checkered"][rawValue]
    }
}

/// Always-visible header: cash, income rate, level, reputation and active boost.
struct HUDView: View {
    @Environment(GameState.self) private var game
    @Binding var showMenu: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(Fmt.cash(game.cash.rounded(.down)))
                        .font(nFont(32, .black))
                        .monospacedDigit()
                        .foregroundStyle(Neon.lime)
                        .shadow(color: Neon.lime.opacity(0.6), radius: 8)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text("+" + Fmt.cash(game.passiveIncome) + "/sec")
                        .font(nFont(13, .heavy))
                        .foregroundStyle(Neon.cyan)
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 4) {
                    Chip(icon: "star.fill", text: Fmt.num(game.rep.rounded(.down)) + " rep", color: Neon.amber)
                    if game.fame > 0 {
                        Chip(icon: "crown.fill", text: "\(game.fame) fame", color: Neon.pink)
                    }
                }
                Button {
                    showMenu = true
                } label: {
                    IconBadge(symbol: "line.3.horizontal", color: .white, size: 38)
                }
                .buttonStyle(PressStyle())
            }
            HStack(spacing: 8) {
                Text("LV \(game.level)")
                    .font(nFont(12, .black))
                    .foregroundStyle(Neon.cyan)
                NeonBar(value: game.xp / game.xpNeeded, color: Neon.cyan, height: 6)
                if game.dynoActive {
                    Chip(icon: "bolt.fill",
                         text: Fmt.mult(game.dynoBoostMult) + " " + Fmt.time(game.dynoBoostEnd.timeIntervalSince(game.now)),
                         color: Neon.pink)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 6)
        .padding(.bottom, 10)
    }
}

struct TabBar: View {
    @Environment(GameState.self) private var game
    @Binding var tab: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.rawValue) { item in
                Button {
                    tab = item
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: item.icon)
                            .font(.system(size: 19, weight: .bold))
                            .frame(height: 24)
                            .overlay(alignment: .topTrailing) {
                                if badge(item) {
                                    Circle().fill(Neon.pink).frame(width: 9, height: 9)
                                        .glow(Neon.pink, radius: 3)
                                        .offset(x: 7, y: -3)
                                }
                            }
                        Text(item.title).font(nFont(10, .heavy))
                    }
                    .foregroundStyle(tab == item ? Neon.cyan : Color.white.opacity(0.45))
                    .shadow(color: tab == item ? Neon.cyan.opacity(0.7) : .clear, radius: 6)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 9)
                    .padding(.bottom, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .background(Neon.panel.ignoresSafeArea(edges: .bottom))
        .overlay(alignment: .top) {
            Rectangle().fill(Neon.purple.opacity(0.4)).frame(height: 1)
        }
    }

    private func badge(_ item: AppTab) -> Bool {
        switch item {
        case .yard: !game.crates.isEmpty
        case .meets: game.anyEventReady
        case .dyno: game.dynoReady && !game.dynoActive
        default: false
        }
    }
}

struct ToastStack: View {
    @Environment(GameState.self) private var game

    var body: some View {
        VStack(spacing: 6) {
            ForEach(game.toasts) { toast in
                HStack(spacing: 8) {
                    Image(systemName: toast.icon).foregroundStyle(toast.color)
                    Text(toast.text).font(nFont(13, .heavy)).foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(Neon.panelHi, in: Capsule())
                .overlay(Capsule().strokeBorder(toast.color.opacity(0.6), lineWidth: 1))
                .shadow(color: toast.color.opacity(0.4), radius: 8)
                .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
        }
        .padding(.top, 92)
        .animation(.spring(duration: 0.3), value: game.toasts)
        .allowsHitTesting(false)
    }
}

struct OfflineOverlay: View {
    @Environment(GameState.self) private var game
    let report: OfflineReport

    var body: some View {
        ZStack {
            Color.black.opacity(0.8).ignoresSafeArea()
            VStack(spacing: 14) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(Neon.purple)
                    .glow(Neon.purple, radius: 8)
                Text("While you were out…").font(nFont(22, .black)).foregroundStyle(.white)
                Text("The crew kept wrenching for " + Fmt.time(report.seconds))
                    .font(nFont(13, .bold)).foregroundStyle(Neon.dim)
                Text("+" + Fmt.cash(report.cash))
                    .font(nFont(42, .black)).foregroundStyle(Neon.lime).glow(Neon.lime, radius: 8)
                if report.capped {
                    Text("Offline earnings capped at " + Fmt.time(game.offlineCap) + ". Upgrade the Crew Lounge to extend it.")
                        .font(nFont(11, .bold)).foregroundStyle(Neon.amber).multilineTextAlignment(.center)
                }
                CostButton(title: "Back to work", color: Neon.lime) {
                    game.offlineReport = nil
                }
            }
            .padding(26)
            .frame(maxWidth: 330)
            .panel(Neon.purple.opacity(0.6), radius: 26)
        }
    }
}
