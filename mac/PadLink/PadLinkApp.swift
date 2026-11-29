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
        Text("Durum: \(statusText)")
        Text("PIN: \(state.pin)")
        Text("Cihaz: \(state.deviceName ?? "—")")
        Divider()
        if state.accessibilityTrusted {
            Text("Erişilebilirlik izni: verildi ✓")
        } else {
            Button("Erişilebilirlik iznini aç…") { state.openAccessibilitySettings() }
        }
        Button("Yeni PIN oluştur") { state.regeneratePin() }
        Toggle("Girişte başlat", isOn: Binding(
            get: { state.launchAtLogin },
            set: { state.setLaunchAtLogin($0) }
        ))
        Divider()
        Button("Çıkış") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    private var statusText: String {
        switch state.status {
        case .waiting: "Bağlantı bekleniyor"
        case .connected: "Bağlı"
        case .lost: "Bağlantı koptu"
        case .failed(let reason): "Hata – \(reason)"
        }
    }
}
