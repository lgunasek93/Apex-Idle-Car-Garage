import SwiftUI

/// Menu: prestige ("relocate"), lifetime stats and settings.
struct MenuSheet: View {
    @Environment(GameState.self) private var game
    @Environment(\.dismiss) private var dismiss
    @State private var confirmRelocate = false
    @State private var confirmErase = false

    var body: some View {
        @Bindable var game = game
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Text("Garage Office").font(nFont(24, .black)).foregroundStyle(.white)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        IconBadge(symbol: "xmark", color: .white, size: 36)
                    }
                    .buttonStyle(PressStyle())
                }

                relocateCard

                SectionTitle(text: "Stats", color: Neon.cyan)
                VStack(spacing: 0) {
                    stat("All-time earnings", Fmt.cash(game.totalEarnings))
                    stat("This location", Fmt.cash(game.runEarnings))
                    stat("Wrench taps", Fmt.num(Double(game.totalTaps)))
                    stat("Jobs finished", Fmt.num(Double(game.jobsDone)))
                    stat("Offline earnings cap", Fmt.time(game.offlineCap))
                    stat("Collection bonus", Fmt.mult(game.collectionMult))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .panel()

                SectionTitle(text: "Settings", color: Neon.purple)
                Toggle(isOn: $game.hapticsOn) {
                    Text("Haptic feedback").font(nFont(15, .heavy)).foregroundStyle(.white)
                }
                .tint(Neon.lime)
                .padding(14)
                .panel()

                Button(role: .destructive) {
                    confirmErase = true
                } label: {
                    Text("Erase save and start over")
                        .font(nFont(14, .heavy))
                        .foregroundStyle(Neon.red)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .panel(Neon.red.opacity(0.4))
                }
                .buttonStyle(PressStyle())

                #if DEBUG
                debugTools
                #endif
            }
            .padding(18)
        }
        .scrollIndicators(.hidden)
        .background(Neon.bg)
        .preferredColorScheme(.dark)
        .confirmationDialog("Relocate the garage?", isPresented: $confirmRelocate, titleVisibility: .visible) {
            Button("Relocate for +\(game.fameGain) fame") {
                game.relocate()
                dismiss()
            }
            Button("Not yet", role: .cancel) {}
        } message: {
            Text("You'll start over with the Mako in a fresh shop. Cash, crew, equipment, cars, level and rep reset. Fame, salvaged parts and crates stay.")
        }
        .confirmationDialog("Erase everything?", isPresented: $confirmErase, titleVisibility: .visible) {
            Button("Erase save", role: .destructive) {
                game.hardReset()
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This wipes all progress including fame. It can't be undone.")
        }
    }

    private var relocateCard: some View {
        let gain = game.fameGain
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                IconBadge(symbol: "crown.fill", color: Neon.pink, size: 50)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Relocate").font(nFont(18, .black)).foregroundStyle(.white)
                    Text("\(game.fame) fame · " + Fmt.mult(game.fameMult) + " all income")
                        .font(nFont(13, .heavy)).foregroundStyle(Neon.pink)
                }
                Spacer(minLength: 0)
            }
            Text("Sell up and reopen somewhere bigger. You restart from the single bay, but every fame point is a permanent +10% to all income.")
                .font(nFont(12, .bold)).foregroundStyle(Neon.dim)
                .fixedSize(horizontal: false, vertical: true)
            if gain > 0 {
                CostButton(title: "Relocate now", cost: "+\(gain) fame", color: Neon.pink) {
                    confirmRelocate = true
                }
                .frame(maxWidth: .infinity)
            } else {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Earn \(Fmt.cash(1_000_000)) at this location to earn a fame point")
                        .font(nFont(12, .heavy)).foregroundStyle(Neon.amber)
                    NeonBar(value: game.runEarnings / 1_000_000, color: Neon.pink, height: 6)
                }
            }
        }
        .padding(14)
        .panel(Neon.pink.opacity(0.45), radius: 20)
    }

    private func stat(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name).font(nFont(13, .bold)).foregroundStyle(Neon.dim)
            Spacer()
            Text(value).font(nFont(14, .black)).monospacedDigit().foregroundStyle(.white)
        }
        .padding(.vertical, 7)
    }

    #if DEBUG
    private var debugTools: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle(text: "Developer (debug builds only)", color: Neon.amber)
            HStack(spacing: 8) {
                CostButton(title: "Cash ×1000", color: Neon.amber) {
                    game.debugGrant(cash: max(10_000, game.cash * 999))
                }
                CostButton(title: "+500 rep", color: Neon.amber) {
                    game.debugGrant(rep: 500)
                }
            }
            HStack(spacing: 8) {
                CostButton(title: "+3 levels", color: Neon.amber) {
                    game.debugGrant(levels: 3)
                }
                CostButton(title: "Skip timers", color: Neon.amber) {
                    game.debugSkipTimers()
                }
            }
        }
    }
    #endif
}
