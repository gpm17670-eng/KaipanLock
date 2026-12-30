import SwiftUI

@main
struct KaipanLockApp: App {
    @StateObject private var model = GuardModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(model)
        }
    }
}
