import SwiftUI

@main
struct CameraGuideApp: App {
    @State private var store = GuideStore()

    var body: some SwiftUI.Scene {
        WindowGroup {
            HomeView()
                .environment(store)
                .preferredColorScheme(.dark)
                .tint(Theme.amber)
        }
    }
}
