import SwiftUI

@main
struct AlgoQuestApp: App {
    #if DEBUG
    init() { TestLaunch.apply() }
    #endif

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
