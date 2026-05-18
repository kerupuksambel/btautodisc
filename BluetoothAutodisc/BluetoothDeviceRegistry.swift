import Foundation
import IOBluetooth

struct PairedDevice: Identifiable, Hashable {
    let name: String
    let addressString: String
    var id: String { addressString }
}

final class BluetoothDeviceRegistry {
    func paired() -> [PairedDevice] {
        let raw = IOBluetoothDevice.pairedDevices()
        NSLog("[BluetoothAutodisc] pairedDevices() returned: %@",
              raw == nil ? "nil" : "array of \(raw!.count)")
        guard let raw else { return [] }
        let devices = raw.compactMap { $0 as? IOBluetoothDevice }
        let mapped: [PairedDevice] = devices.compactMap { device in
            guard let address = device.addressString else { return nil }
            let displayName = device.name
                ?? device.nameOrAddress
                ?? address
            return PairedDevice(name: displayName, addressString: address)
        }
        NSLog("[BluetoothAutodisc] mapped %d devices", mapped.count)
        return mapped
    }

    @discardableResult
    func disconnect(addressString: String) -> Bool {
        guard let device = IOBluetoothDevice(addressString: addressString) else {
            return false
        }
        return device.closeConnection() == kIOReturnSuccess
    }
}
