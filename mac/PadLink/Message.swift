import Foundation

/// iPhone ile Mac arasındaki tek UDP datagramı = tek JSON nesnesi.
/// Tüm alanlar opsiyonel; hangi alanların dolu olduğu `t` (tip) alanına bağlıdır.
struct Message: Decodable {
    let t: String
    var dx: Double?
    var dy: Double?
    /// Fare tuşu: "left" | "right"
    var b: String?
    /// "text" mesajındaki metin
    var s: String?
    /// "key" mesajındaki özel tuş
    var k: String?
    /// "swipe" mesajında yön: "up" | "down" | "left" | "right"
    var d: String?
    /// "hello" mesajındaki PIN ve cihaz adı
    var pin: String?
    var n: String?
}

enum Reply {
    static func hello(ok: Bool, macName: String) -> Data {
        let obj: [String: Any] = ["t": "hello", "ok": ok, "n": macName]
        return (try? JSONSerialization.data(withJSONObject: obj)) ?? Data()
    }

    static let pong = Data(#"{"t":"pong"}"#.utf8)
}
