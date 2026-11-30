import Foundation
import Network
import os

let log = Logger(subsystem: "com.padlink.mac", category: "server")

/// UDP 50505'i dinler, aynı listener üzerinden `_padlink._udp` Bonjour yayını yapar,
/// PIN ile eşleşen cihazdan gelen mesajları `EventInjector`'a iletir.
///
/// Tüm değişken durum `queue` üzerinde yaşar (Network callback'leri de bu kuyrukta
/// çalışır); ana thread hiçbir zaman ağ veya olay üretimi için kullanılmaz.
final class PadServer: @unchecked Sendable {
    static let port: NWEndpoint.Port = 50505
    static let serviceType = "_padlink._udp"
    /// Bu süre boyunca paket gelmezse bağlantı "koptu" sayılır (iPhone 1 sn'de bir ping atar).
    static let liveness: TimeInterval = 3
    static let maxPinFailures = 5
    static let lockout: TimeInterval = 60

    private let queue = DispatchQueue(label: "padlink.server", qos: .userInteractive)
    private let state: AppState
    private let macName = Host.current().localizedName ?? "Mac"
    private let decoder = JSONDecoder()
    private let injector = EventInjector()

    // --- yalnızca `queue` üzerinde erişilir ---
    private var pin: String
    private var listener: NWListener?
    private var timer: DispatchSourceTimer?
    private var connections: [ObjectIdentifier: (connection: NWConnection, lastSeen: Date)] = [:]
    private var pairedHost: String?
    private var pairedName: String?
    private var lastPacket = Date.distantPast
    private var failures: [String: (count: Int, lockedUntil: Date)] = [:]
    private var published: AppState.Status = .waiting

    init(pin: String, state: AppState) {
        self.pin = pin
        self.state = state
    }

    func start() {
        queue.async { self.startListener() }
    }

    /// PIN değişince mevcut eşleşme düşer; iPhone eski PIN'le tekrar denediğinde
    /// reddedilir ve kullanıcıdan yeni PIN'i ister.
    func setPin(_ newPin: String) {
        queue.async {
            self.pin = newPin
            self.pairedHost = nil
            self.pairedName = nil
            self.failures = [:]
            self.injector.releaseAll()
            self.updateStatus(force: true)
        }
    }

    // MARK: - Listener

    private func startListener() {
        openListener()
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now() + 1, repeating: 1)
        timer.setEventHandler { [weak self] in self?.tick() }
        timer.resume()
        self.timer = timer
    }

    /// Port meşgulse (ör. eski bir kopya hâlâ çalışıyorsa) birkaç saniyede bir
    /// yeniden dener; port boşalınca kendiliğinden toparlanır.
    private func openListener() {
        do {
            let listener = try NWListener(using: .udp, on: Self.port)
            listener.service = NWListener.Service(type: Self.serviceType)
            listener.stateUpdateHandler = { [weak self, weak listener] newState in
                guard let self, case .failed(let error) = newState else { return }
                log.error("listener failed: \(error.localizedDescription, privacy: .public)")
                listener?.cancel()
                self.listener = nil
                self.publish(.failed(String(localized: "Port \(Int(Self.port.rawValue)) in use")))
                self.queue.asyncAfter(deadline: .now() + 3) { self.openListener() }
            }
            listener.newConnectionHandler = { [weak self] connection in
                self?.accept(connection)
            }
            listener.start(queue: queue)
            self.listener = listener
        } catch {
            publish(.failed(error.localizedDescription))
            queue.asyncAfter(deadline: .now() + 3) { self.openListener() }
        }
    }

    /// UDP'de NWListener her uzak uç (IP:port) için bir NWConnection üretir.
    private func accept(_ connection: NWConnection) {
        connections[ObjectIdentifier(connection)] = (connection, Date())
        connection.start(queue: queue)
        receive(on: connection)
    }

    private func receive(on connection: NWConnection) {
        connection.receiveMessage { [weak self] data, _, _, error in
            guard let self else { return }
            if let data, !data.isEmpty {
                self.handle(data, from: connection)
            }
            if error == nil {
                self.receive(on: connection)
            } else {
                self.drop(connection)
            }
        }
    }

    private func drop(_ connection: NWConnection) {
        connection.cancel()
        connections[ObjectIdentifier(connection)] = nil
    }

    /// Her saniye: boşta kalan bağlantıları temizle, bağlı/koptu durumunu güncelle.
    private func tick() {
        let now = Date()
        for (_, entry) in connections where now.timeIntervalSince(entry.lastSeen) > 15 {
            drop(entry.connection)
        }
        updateStatus()
    }

    // MARK: - Mesajlar

    private func handle(_ data: Data, from connection: NWConnection) {
        connections[ObjectIdentifier(connection)]?.lastSeen = Date()
        guard let message = try? decoder.decode(Message.self, from: data),
              let host = Self.host(of: connection) else { return }

        if message.t == "hello" {
            handleHello(message, host: host, connection: connection)
            return
        }
        // Eşleşmemiş IP'lerden gelen her şey yok sayılır.
        guard host == pairedHost else {
            log.debug("ignored \(message.t, privacy: .public) from unpaired \(host, privacy: .public)")
            return
        }
        lastPacket = Date()

        switch message.t {
        case "ping":
            connection.send(content: Reply.pong, completion: .idempotent)
        case "move":
            injector.move(dx: message.dx ?? 0, dy: message.dy ?? 0)
        case "click":
            injector.click(button: message.b ?? "left")
        case "down":
            injector.button(down: true)
        case "up":
            injector.button(down: false)
        case "scroll":
            injector.scroll(dx: message.dx ?? 0, dy: message.dy ?? 0)
        case "text":
            if let text = message.s { injector.type(String(text.prefix(512))) }
        case "swipe":
            if let direction = message.d { injector.swipe(direction) }
        case "key":
            if let key = message.k { injector.key(key) }
        default:
            break
        }
        updateStatus()
    }

    private func handleHello(_ message: Message, host: String, connection: NWConnection) {
        let now = Date()
        if let entry = failures[host], entry.lockedUntil > now { return }

        let ok = message.pin == pin
        log.notice("hello from \(host, privacy: .public) name=\(message.n ?? "-", privacy: .public) ok=\(ok)")
        if ok {
            failures[host] = nil
            pairedHost = host
            pairedName = message.n ?? host
            lastPacket = now
        } else {
            var entry = failures[host] ?? (0, .distantPast)
            entry.count += 1
            if entry.count >= Self.maxPinFailures {
                entry = (0, now.addingTimeInterval(Self.lockout))
            }
            failures[host] = entry
        }
        connection.send(content: Reply.hello(ok: ok, macName: macName), completion: .idempotent)
        updateStatus(force: ok)
    }

    // MARK: - Durum

    private func updateStatus(force: Bool = false) {
        let status: AppState.Status
        if pairedHost == nil {
            status = .waiting
        } else if Date().timeIntervalSince(lastPacket) < Self.liveness {
            status = .connected
        } else {
            status = .lost
        }
        guard force || status != published else { return }
        if status != .connected { injector.releaseAll() }
        publish(status)
    }

    private func publish(_ status: AppState.Status) {
        published = status
        let name = pairedName
        let state = state
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                state.status = status
                state.deviceName = name
            }
        }
    }

    private static func host(of connection: NWConnection) -> String? {
        guard case .hostPort(let host, _) = connection.endpoint else { return nil }
        return "\(host)"
    }
}
