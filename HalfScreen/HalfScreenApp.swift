import SwiftUI

@main
struct HalfScreenApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        MenuBarExtra("半屏", systemImage: "rectangle.split.2x1") {
            MenuView()
                .environmentObject(model)
        }
        .menuBarExtraStyle(.window)
    }
}
