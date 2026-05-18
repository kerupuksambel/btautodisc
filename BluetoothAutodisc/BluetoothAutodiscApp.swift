import SwiftUI

@main
struct BluetoothAutodiscApp: App {
    @StateObject private var model = AppModel()

    init() {
        NSLog("[BluetoothAutodisc] app launched")
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContentView()
                .environmentObject(model)
        } label: {
            Label("BT Autodisc", systemImage: "bolt.horizontal.circle")
        }
        .menuBarExtraStyle(.window)
    }
}
