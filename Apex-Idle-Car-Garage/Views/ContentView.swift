import SwiftUI

struct ContentView: View {
    @Environment(GameState.self) private var game
    @Environment(\.scenePhase) private var scenePhase
    @State private var tab: AppTab = .garage
    @State private var showMenu = false

    var body: some View {
        ZStack {
            Neon.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                HUDView(showMenu: $showMenu)
                screen
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                TabBar(tab: $tab)
            }

            ToastStack()

            if let event = game.activeEvent {
                EventOverlay(event: event)
                    .transition(.opacity)
            }
            if let reward = game.crateReveal {
                CrateRevealOverlay(reward: reward)
            }
            if let report = game.offlineReport {
                OfflineOverlay(report: report)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: game.activeEvent?.id)
        .preferredColorScheme(.dark)
        .sheet(isPresented: $showMenu) {
            MenuSheet()
        }
        .task {
            // Game loop: passive income, timers and autosave.
            while !Task.isCancelled {
                game.tick()
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                game.handleReturn()
            } else {
                game.save()
            }
        }
    }

    @ViewBuilder private var screen: some View {
        switch tab {
        case .garage: GarageView()
        case .shop: ShopView()
        case .showroom: ShowroomView()
        case .dyno: DynoView()
        case .yard: YardView()
        case .meets: EventsView()
        }
    }
}

#Preview {
    ContentView()
        .environment(GameState())
}
