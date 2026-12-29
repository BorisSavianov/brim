import SwiftUI

@main
struct BrimApp: App {
    @State private var model = AppModel()
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(model)
                .preferredColorScheme(model.colorScheme)
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
                .task {
                    // Catches sunset and midnight while the app stays open.
                    while !Task.isCancelled {
                        try? await Task.sleep(for: .seconds(60))
                        model.refresh()
                    }
                }
        }
        .onChange(of: phase, initial: true) { _, phase in
            if phase == .active {
                model.refresh()
                Tilt.shared.start()
            } else {
                Tilt.shared.stop()
            }
        }
    }
}
