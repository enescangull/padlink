import AppKit
import CoreGraphics

/// iPhone'dan gelen komutları CGEvent'e çevirip HID seviyesine post eder.
/// Yalnızca PadServer'ın kuyruğundan çağrılır (thread-safe değildir).
final class EventInjector {
    private let source = CGEventSource(stateID: .hidSystemState)
    private let doubleClickInterval = NSEvent.doubleClickInterval

    /// Çift tıklama algılaması için: uygulamalar çift tıklamayı `mouseEventClickState`
    /// alanından anlar, bu yüzden ardışık tıklamaları kendimiz saymalıyız.
    private var lastClick: (time: TimeInterval, location: CGPoint, count: Int64) = (0, .zero, 0)
    /// Sürükleme sırasında true: hareketler `leftMouseDragged` olarak gider.
    private var leftDown = false
    /// Pixel scroll tamsayı olduğu için kesirli kalanı bir sonraki pakete taşı.
    private var scrollRemainder = CGPoint.zero

    private var cursor: CGPoint { CGEvent(source: nil)?.location ?? .zero }

    // MARK: - Hareket

    func move(dx: Double, dy: Double) {
        let from = cursor
        let to = Self.clampToDisplays(CGPoint(x: from.x + dx, y: from.y + dy), from: from)
        guard let event = CGEvent(mouseEventSource: source, mouseType: leftDown ? .leftMouseDragged : .mouseMoved,
                                  mouseCursorPosition: to, mouseButton: .left) else { return }
        event.setIntegerValueField(.mouseEventDeltaX, value: Int64(dx.rounded()))
        event.setIntegerValueField(.mouseEventDeltaY, value: Int64(dy.rounded()))
        event.post(tap: .cghidEventTap)
    }

    // MARK: - Tıklama

    func click(button: String) {
        let location = cursor
        if button == "right" {
            postMouse(.rightMouseDown, at: location, button: .right, clickCount: 1)
            postMouse(.rightMouseUp, at: location, button: .right, clickCount: 1)
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        let near = hypot(location.x - lastClick.location.x, location.y - lastClick.location.y) < 6
        let count: Int64 = (near && now - lastClick.time < doubleClickInterval) ? lastClick.count + 1 : 1
        lastClick = (now, location, count)
        postMouse(.leftMouseDown, at: location, button: .left, clickCount: count)
        postMouse(.leftMouseUp, at: location, button: .left, clickCount: count)
    }

    /// Sürükle-bırak başlangıcı/bitişi (yalnızca sol tuş).
    func button(down: Bool) {
        guard down != leftDown else { return }
        leftDown = down
        lastClick = (0, .zero, 0)
        postMouse(down ? .leftMouseDown : .leftMouseUp, at: cursor, button: .left, clickCount: 1)
    }

    /// Bağlantı koparsa basılı kalan tuşu bırak (yoksa sistem "sürüklüyor" durumunda kalır).
    func releaseAll() {
        button(down: false)
    }

    private func postMouse(_ type: CGEventType, at location: CGPoint, button: CGMouseButton, clickCount: Int64) {
        guard let event = CGEvent(mouseEventSource: source, mouseType: type,
                                  mouseCursorPosition: location, mouseButton: button) else { return }
        event.setIntegerValueField(.mouseEventClickState, value: clickCount)
        event.post(tap: .cghidEventTap)
    }

    // MARK: - Scroll

    func scroll(dx: Double, dy: Double) {
        let x = dx + scrollRemainder.x, y = dy + scrollRemainder.y
        let wheelY = Int32(y.rounded(.towardZero)), wheelX = Int32(x.rounded(.towardZero))
        scrollRemainder = CGPoint(x: x - Double(wheelX), y: y - Double(wheelY))
        guard wheelX != 0 || wheelY != 0,
              let event = CGEvent(scrollWheelEvent2Source: source, units: .pixel,
                                  wheelCount: 2, wheel1: wheelY, wheel2: wheelX, wheel3: 0) else { return }
        event.post(tap: .cghidEventTap)
    }

    // MARK: - Klavye

    /// Düzenden bağımsız Unicode yazım: her karakter ayrı keyDown/keyUp çiftiyle,
    /// `keyboardSetUnicodeString` taşınarak gönderilir (ç, ğ, ı, İ, ö, ş, ü, emoji…).
    func type(_ text: String) {
        for character in text {
            let utf16 = Array(String(character).utf16)
            for isDown in [true, false] {
                guard let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: isDown) else { continue }
                event.flags = []
                event.keyboardSetUnicodeString(stringLength: utf16.count, unicodeString: utf16)
                event.post(tap: .cghidEventTap)
            }
        }
    }

    /// Özel tuşlar sanal tuş koduyla gider (kVK_Return, kVK_Delete, kVK_Tab, kVK_Escape).
    func key(_ name: String) {
        let codes: [String: CGKeyCode] = ["enter": 36, "backspace": 51, "tab": 48, "esc": 53]
        guard let code = codes[name] else { return }
        for isDown in [true, false] {
            guard let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: isDown) else { continue }
            event.flags = []
            event.post(tap: .cghidEventTap)
        }
    }

    // MARK: - Üç parmak hareketleri

    /// macOS trackpad'iyle aynı eşleme, sistemin varsayılan Mission Control
    /// kısayolları üzerinden (Sistem Ayarları → Klavye → Kısayollar → Mission Control):
    /// yukarı ⌃↑ Mission Control, aşağı ⌃↓ uygulama pencereleri,
    /// sola ⌃→ sağdaki alan, sağa ⌃← soldaki alan (içerik parmağı takip eder).
    func swipe(_ direction: String) {
        let arrows: [String: CGKeyCode] = ["up": 126, "down": 125, "left": 124, "right": 123]
        guard let arrow = arrows[direction] else { return }
        let control: CGKeyCode = 59
        // Gerçek ok tuşları bu bayraklarla gelir; Mission Control eşleşmesi için gerekli.
        let arrowFlags: CGEventFlags = [.maskControl, .maskSecondaryFn, .maskNumericPad]
        postKey(control, down: true, flags: .maskControl)
        postKey(arrow, down: true, flags: arrowFlags)
        postKey(arrow, down: false, flags: arrowFlags)
        postKey(control, down: false, flags: [])
    }

    private func postKey(_ code: CGKeyCode, down: Bool, flags: CGEventFlags) {
        guard let event = CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: down) else { return }
        event.flags = flags
        event.post(tap: .cghidEventTap)
    }

    // MARK: - Çoklu ekran

    /// Hedef nokta herhangi bir aktif ekranın içindeyse olduğu gibi kalır (ekranlar arası
    /// geçiş böyle çalışır); değilse imlecin bulunduğu ekranın kenarına sıkıştırılır.
    static func clampToDisplays(_ point: CGPoint, from origin: CGPoint) -> CGPoint {
        let displays = activeDisplayBounds()
        if displays.contains(where: { $0.contains(point) }) { return point }
        guard let home = displays.first(where: { $0.contains(origin) }) ?? displays.first else { return point }
        return CGPoint(x: min(max(point.x, home.minX), home.maxX - 1),
                       y: min(max(point.y, home.minY), home.maxY - 1))
    }

    private static func activeDisplayBounds() -> [CGRect] {
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(0, nil, &count) == .success, count > 0 else { return [] }
        var ids = [CGDirectDisplayID](repeating: 0, count: Int(count))
        guard CGGetActiveDisplayList(count, &ids, &count) == .success else { return [] }
        return ids.prefix(Int(count)).map { CGDisplayBounds($0) }
    }
}
