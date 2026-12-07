import SwiftUI

@main
struct CameraGuideApp: App {
    @State private var store = GuideStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Theme.amber)
        }
    }
}
