import SwiftUI

@main
struct PadLinkApp: App {
    @State private var state: AppState

    init() {
        let state = AppState()
        state.start()
        _state = State(initialValue: state)
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(state: state)
        } label: {
            Image(systemName: state.status == .connected ? "hand.point.up.left.fill" : "hand.point.up.left")
        }
        .menuBarExtraStyle(.menu)
    }
}

private struct MenuContent: View {
    let state: AppState

    var body: some View {
        Text("Status: \(statusText)")
        Text("PIN: \(state.pin)")
        Text("Device: \(state.deviceName ?? "—")")
        Divider()
        if state.accessibilityTrusted {
            Text("Accessibility permission: granted ✓")
        } else {
            Button("Open Accessibility settings…") { state.openAccessibilitySettings() }
        }
        Button("Generate new PIN") { state.regeneratePin() }
        Toggle("Launch at login", isOn: Binding(
            get: { state.launchAtLogin },
            set: { state.setLaunchAtLogin($0) }
        ))
        Divider()
        Button("Quit") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    private var statusText: String {
        switch state.status {
        case .waiting: String(localized: "Waiting for connection")
        case .connected: String(localized: "Connected")
        case .lost: String(localized: "Connection lost")
        case .failed(let reason): String(localized: "Error – \(reason)")
        }
    }
}
