import GameController
import SwiftUI

struct ControllerConnectionControls: View {
    @Environment(\.scenePhase) private var scenePhase
    @State private var connectedControllerCount = 0
    @State private var discoveryID: UUID?
    @State private var searchFinished = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            status
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(StratixTheme.Colors.textPrimary)

            connectionButton

            Text("Put your controller in pairing mode. On Xbox, hold the Pair button until the Xbox light flashes. If it isn't found here, pair it in Apple TV Settings > Remotes and Devices > Bluetooth, then return to the app.")
                .font(.footnote)
                .foregroundStyle(StratixTheme.Colors.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("controller_pairing_instructions")
        }
        .onAppear(perform: refreshConnectionStatus)
        .onDisappear(perform: stopDiscovery)
        .onReceive(NotificationCenter.default.publisher(for: .GCControllerDidConnect).receive(on: DispatchQueue.main)) { _ in
            let previousCount = connectedControllerCount
            refreshConnectionStatus()
            if connectedControllerCount > previousCount {
                stopDiscovery()
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .GCControllerDidDisconnect).receive(on: DispatchQueue.main)) { _ in
            refreshConnectionStatus()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                refreshConnectionStatus()
            } else if phase == .background {
                stopDiscovery()
            }
        }
    }

    private var connectionButton: some View {
        Button {
            if discoveryID == nil {
                startDiscovery()
            } else {
                stopDiscovery()
            }
        } label: {
            FocusAwareView { isFocused in
                Label {
                    Text(discoveryID == nil ? "Connect Controller" : "Stop Searching")
                } icon: {
                    Image(systemName: "gamecontroller")
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isFocused ? Color.black : StratixTheme.Colors.textPrimary)
                .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
                .padding(.horizontal, 16)
                .background(Capsule().fill(isFocused ? StratixTheme.Colors.focusTint : Color.white.opacity(0.06)))
                .gamePassFocusRing(isFocused: isFocused, cornerRadius: 24)
            }
        }
        .buttonStyle(CloudLibraryTVButtonStyle())
        .accessibilityIdentifier("controller_connect_button")
    }

    private var status: Text {
        if discoveryID != nil {
            Text("Searching for a controller…")
        } else if connectedControllerCount > 0 {
            Text("Controller connected")
        } else if searchFinished {
            Text("No compatible controller found")
        } else {
            Text("No controller connected")
        }
    }

    private func refreshConnectionStatus() {
        connectedControllerCount = GCController.controllers().count { $0.extendedGamepad != nil }
    }

    private func startDiscovery() {
        refreshConnectionStatus()
        let id = UUID()
        discoveryID = id
        searchFinished = false
        GCController.startWirelessControllerDiscovery {
            Task { @MainActor in
                guard discoveryID == id else { return }
                discoveryID = nil
                searchFinished = true
                refreshConnectionStatus()
            }
        }
    }

    private func stopDiscovery() {
        guard discoveryID != nil else { return }
        discoveryID = nil
        GCController.stopWirelessControllerDiscovery()
    }
}
