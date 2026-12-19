import SwiftUI

@main
struct Buds3FEiOSApp: App {
    @State private var coordinator = BudsDataCoordinator()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(coordinator: coordinator)
                .task {
                    coordinator.start()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    coordinator.handleScenePhase(isActive: newPhase == .active)
                }
        }
    }
}
