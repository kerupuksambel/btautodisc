import Foundation
import IOBluetooth

struct PairedDevice: Identifiable, Hashable {
    let name: String
    let addressString: String
    var id: String { addressString }
}

private extension IOBluetoothDevice {
    /// Unpair this device. Wraps `-[IOBluetoothDevice remove]`, which has
    /// existed since 10.5 but isn't always surfaced in Swift's public
    /// signature — using `perform` with an explicit selector keeps this
    /// working across SDK versions.
    @discardableResult
    func requestUnpair() -> Bool {
        let sel = Selector(("remove"))
        guard responds(to: sel) else { return false }
        _ = perform(sel)
        return true
    }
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
    func unpair(addressString: String) -> Bool {
        guard let device = IOBluetoothDevice(addressString: addressString) else {
            return false
        }
        // Kill any active audio/HID stream immediately so the user isn't
        // waiting on the unpair to take effect before the sound stops.
        _ = device.closeConnection()
        return device.requestUnpair()
    }
}
