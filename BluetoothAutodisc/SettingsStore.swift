import Foundation

struct SettingsStore {
    private static let key = "enabledDeviceAddresses"

    func load() -> Set<String> {
        Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
    }

    func save(_ addresses: Set<String>) {
        UserDefaults.standard.set(Array(addresses), forKey: Self.key)
    }
}
