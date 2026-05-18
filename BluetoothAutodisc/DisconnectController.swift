import Foundation
import IOBluetooth

@MainActor
final class DisconnectController {
    private let lidMonitor: LidMonitor
    private let registry: BluetoothDeviceRegistry
    private let targets: @MainActor () -> Set<String>
    private let lock = NSLock()
    private var cachedTargets: Set<String> = []

    init(
        lidMonitor: LidMonitor,
        registry: BluetoothDeviceRegistry,
        targets: @escaping @MainActor () -> Set<String>
    ) {
        self.lidMonitor = lidMonitor
        self.registry = registry
        self.targets = targets
    }

    func start() {
        syncTargets()
        lidMonitor.setOnLidClose { [weak self] in
            self?.disconnectNow()
        }
    }

    func syncTargets() {
        let current = targets()
        lock.lock()
        cachedTargets = current
        lock.unlock()
        NSLog("[BluetoothAutodisc] synced targets: %@", current.joined(separator: ", "))
    }

    private func disconnectNow() {
        lock.lock()
        let addresses = cachedTargets
        lock.unlock()
        NSLog("[BluetoothAutodisc] lid closed — disconnecting %d device(s)", addresses.count)
        for address in addresses {
            guard let device = IOBluetoothDevice(addressString: address) else {
                NSLog("[BluetoothAutodisc]   %@ — device not found", address)
                continue
            }
            let result = device.closeConnection()
            NSLog("[BluetoothAutodisc]   %@ — closeConnection: %d", address, result)
        }
    }

    func stop() {
        lidMonitor.setOnLidClose(nil)
    }
}
