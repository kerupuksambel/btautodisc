import Foundation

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
            self?.handleLidClose()
        }
    }

    func syncTargets() {
        let current = targets()
        lock.lock()
        cachedTargets = current
        lock.unlock()
        NSLog("[BluetoothAutodisc] synced targets: %@", current.joined(separator: ", "))
    }

    private func handleLidClose() {
        lock.lock()
        let addresses = cachedTargets
        lock.unlock()

        NSLog("[BluetoothAutodisc] lid closed — unpairing %d device(s)", addresses.count)
        for address in addresses {
            let ok = registry.unpair(addressString: address)
            NSLog("[BluetoothAutodisc]   %@ — unpair: %@", address, ok ? "ok" : "failed")
        }
    }

    func stop() {
        lidMonitor.setOnLidClose(nil)
    }
}
