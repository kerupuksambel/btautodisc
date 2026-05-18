import Foundation
import Combine
import SwiftUI

@MainActor
final class AppModel: ObservableObject {
    @Published var pairedDevices: [PairedDevice] = []
    @Published var enabled: Set<String> {
        didSet {
            settings.save(enabled)
            controller?.syncTargets()
        }
    }
    @Published private(set) var lidMonitorAvailable: Bool

    private let registry = BluetoothDeviceRegistry()
    private let settings = SettingsStore()
    private let lidMonitor: LidMonitor?
    private var controller: DisconnectController?

    init() {
        let btUsage = Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription") as? String
        NSLog("[BluetoothAutodisc] NSBluetoothAlwaysUsageDescription: %@", btUsage ?? "<MISSING>")
        NSLog("[BluetoothAutodisc] bundle id: %@", Bundle.main.bundleIdentifier ?? "<none>")

        self.enabled = SettingsStore().load()
        let monitor = LidMonitor()
        self.lidMonitor = monitor
        self.lidMonitorAvailable = (monitor != nil)

        if let monitor {
            let controller = DisconnectController(
                lidMonitor: monitor,
                registry: registry,
                targets: { [weak self] in self?.enabled ?? [] }
            )
            controller.start()
            self.controller = controller
        }

        refreshDevices()
    }

    func refreshDevices() {
        pairedDevices = registry.paired()
    }

    func setEnabled(_ on: Bool, for address: String) {
        if on { enabled.insert(address) } else { enabled.remove(address) }
    }
}
