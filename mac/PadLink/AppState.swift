import AppKit
import ApplicationServices
import Observation
import ServiceManagement

/// Menü çubuğu arayüzünün gösterdiği durum. Yalnızca ana thread'de değişir;
/// ağ kuyruğu güncellemeleri `@MainActor` üzerine taşıyarak yapar.
@MainActor
@Observable
final class AppState {
    enum Status: Equatable {
        case waiting      // listener hazır, eşleşmiş cihaz yok
        case connected    // eşleşmiş cihazdan son 3 sn içinde paket geldi
        case lost         // eşleşmiş cihaz sustu
        case failed(String)
    }

    /// PIN bir kez üretilir ve saklanır: Mac yeniden başladığında iPhone kayıtlı
    /// PIN'le kendiliğinden yeniden bağlanır. Menüden yenilenebilir.
    private(set) var pin: String = {
        let defaults = UserDefaults.standard
        if let saved = defaults.string(forKey: "pin"), saved.count == 4 { return saved }
        let fresh = AppState.randomPin()
        defaults.set(fresh, forKey: "pin")
        return fresh
    }()
    var launchAtLogin = SMAppService.mainApp.status == .enabled
    var status: Status = .waiting
    var deviceName: String?
    var accessibilityTrusted = false

    private var server: PadServer?
    private var trustTimer: Timer?

    func start() {
        terminateOtherInstances()
        checkAccessibility(prompt: true)
        // İzin verilince menüyü güncellemek için periyodik kontrol (ucuz bir çağrı).
        trustTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in
            MainActor.assumeIsolated { self.checkAccessibility(prompt: false) }
        }
        let server = PadServer(pin: pin, state: self)
        server.start()
        self.server = server
    }

    /// Yeni açılan kopya kazanır: eski kopyalar (ör. önceki Xcode çalıştırması) aynı portu
    /// dinleyip paketleri yutar ve kendi izin durumunu gösterir; bu yüzden kapatılır.
    private func terminateOtherInstances() {
        guard let id = Bundle.main.bundleIdentifier else { return }
        let me = ProcessInfo.processInfo.processIdentifier
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: id)
        where app.processIdentifier != me {
            log.notice("terminating older instance pid=\(app.processIdentifier)")
            if !app.terminate() { app.forceTerminate() }
        }
    }

    func checkAccessibility(prompt: Bool) {
        let key = "AXTrustedCheckOptionPrompt" // kAXTrustedCheckOptionPrompt
        let options = [key: prompt] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        if trusted != accessibilityTrusted || prompt {
            log.notice("accessibility trusted=\(trusted)")
        }
        accessibilityTrusted = trusted
    }

    func regeneratePin() {
        pin = Self.randomPin()
        UserDefaults.standard.set(pin, forKey: "pin")
        server?.setPin(pin)
    }

    private static func randomPin() -> String { String(format: "%04d", Int.random(in: 0...9999)) }

    func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            log.error("launch at login failed: \(error.localizedDescription, privacy: .public)")
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled
    }

    func openAccessibilitySettings() {
        checkAccessibility(prompt: true)
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}
