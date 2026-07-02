import SwiftUI

struct MenuContentView: View {
    @EnvironmentObject var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            header

            if !model.lidMonitorAvailable {
                warningBanner
            }

            Divider()

            if model.pairedDevices.isEmpty {
                Text("No paired devices found.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 12)
            } else {
                deviceList
            }

            Divider()

            HStack {
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .padding(12)
        .frame(width: 340)
        .onAppear { model.refreshDevices() }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Unpair on lid close")
                    .font(.headline)
                Text("Selected devices are removed from the paired list when you close the lid. Re-pair from System Settings to use them again.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer()
            Button {
                model.refreshDevices()
            } label: {
                Image(systemName: "arrow.clockwise")
            }
            .buttonStyle(.borderless)
            .help("Refresh device list")
        }
    }

    private var warningBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
            Text("Lid monitor unavailable — clamshell events will not be observed.")
                .font(.caption)
        }
        .padding(8)
        .background(Color.orange.opacity(0.1))
        .cornerRadius(6)
    }

    private var deviceList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                ForEach(model.pairedDevices) { device in
                    Toggle(isOn: Binding(
                        get: { model.enabled.contains(device.addressString) },
                        set: { model.setEnabled($0, for: device.addressString) }
                    )) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(device.name)
                            Text(device.addressString)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .toggleStyle(.switch)
                }
            }
        }
        .frame(maxHeight: 280)
    }
}
