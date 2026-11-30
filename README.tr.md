# PadLink

[English](README.md) · **Türkçe**

iPhone'u Mac için kablosuz trackpad olarak kullanın.

> Türkçe ve İngilizce kullanılabilir (cihaz diline göre).

```
padlink/
  mobile/   Flutter uygulaması (iOS)
  mac/      Swift + SwiftUI menü çubuğu uygulaması (macOS 26+)
```

## İndir

**iPhone:** TestFlight ile kurun — **[https://testflight.apple.com/join/acxFysvQ](https://testflight.apple.com/join/acxFysvQ)** (ücretsiz [TestFlight](https://apps.apple.com/app/testflight/id899247664) uygulaması gerekir).

**Mac:** Homebrew ile:

```sh
brew tap enescangull/tap
brew trust enescangull/tap
brew install --cask padlink
```

Ya da elle: **[Son sürüm](https://github.com/enescangull/padlink/releases/latest)** → `PadLink-macOS.zip` (universal, macOS 26+). İmzalı ve notarize edilmiştir — zip'i açıp `/Applications`'a taşıyın ve çalıştırın.

## Gereksinimler

- Apple Silicon Mac, macOS 26+, güncel Xcode
- Flutter (stable)
- iPhone ve Mac **aynı Wi‑Fi ağında**

## 1. Mac uygulaması

```sh
cd mac
brew install xcodegen && xcodegen      # PadLink.xcodeproj'u project.yml'den üretir
open PadLink.xcodeproj                 # ⌘R ile çalıştır
```

veya komut satırından:

```sh
xcodebuild -project PadLink.xcodeproj -scheme PadLink -derivedDataPath build build
open build/Build/Products/Debug/PadLink.app
```

Uygulama Dock'ta görünmez; menü çubuğunda el simgesi çıkar. Menüde **PIN**, durum ve bağlı cihaz yazar.
`.xcodeproj` elle düzenlenmez — değişiklikleri `project.yml`'ye yapıp `xcodegen`'i tekrar çalıştırın.

İmzalama "Sign to Run Locally" (ad-hoc), App Sandbox kapalı (CGEvent göndermek için gerekli).

## 2. iPhone uygulaması

En kolayı: [TestFlight](https://testflight.apple.com/join/acxFysvQ) ile kurun. Kaynaktan derlemek için:

```sh
cd mobile
flutter pub get
open ios/Runner.xcworkspace
```

Xcode'da:

1. **Runner** hedefi → **Signing & Capabilities** → *Team* olarak kendi Apple ID'nizi seçin (gerekirse Bundle Identifier'ı benzersiz yapın, ör. `com.adiniz.padlink`).
2. iPhone'u kabloyla bağlayın, üstten cihazı seçin, ⌘R.
3. İlk kurulumda iPhone'da: **Ayarlar → Genel → VPN ve Cihaz Yönetimi** → geliştirici sertifikasına güvenin. iOS 16+ için **Ayarlar → Gizlilik ve Güvenlik → Geliştirici Modu** açık olmalı.

Sonraki çalıştırmalar için `flutter run` da kullanılabilir (cihaz bağlıyken). Akıcı kullanım için `flutter run --release`.

## 3. İzinleri verme sırası

1. **Mac uygulamasını açın.** İlk açılışta Erişilebilirlik izni istenir → **Sistem Ayarları → Gizlilik ve Güvenlik → Erişilebilirlik** → *PadLink*'i açın. (Menüdeki "Erişilebilirlik iznini aç…" aynı sayfayı açar; izin verilince menüde "verildi ✓" görünür.)
2. macOS "yerel ağdaki aygıtları bulma" izni sorarsa **İzin Ver**.
3. **iPhone uygulamasını açın** → "Yerel Ağ" iznine **İzin Ver** (vermezseniz Bonjour keşfi ve UDP çalışmaz; sonradan *Ayarlar → Gizlilik → Yerel Ağ → PadLink*).
4. iPhone'da listeden Mac'i seçin (ya da IP'yi elle yazın), Mac menüsündeki **4 haneli PIN**'i girin → **Bağlan**.

Bağlantı bilgisi saklanır; sonraki açılışlarda otomatik bağlanır. Mac'in IP'si değişirse Bonjour üzerinden yeni adres bulunur.

> ⚠️ **Mac uygulaması her yeniden derlendiğinde Erişilebilirlik izni sıfırlanabilir** (ad-hoc imza her derlemede değişir). İmleç hareket etmiyorsa: Erişilebilirlik listesinde *PadLink*'i **−** ile kaldırın, uygulamayı yeniden başlatıp tekrar ekleyin/açın.

> PIN her Mac uygulaması açılışında yeniden üretilir; yeni PIN'le bağlanmak için iPhone'daki durum rozetine dokunun.

## Günlük kullanım için kurulum

```sh
# Mac: release derle, /Applications'a kur
cd mac && xcodegen
xcodebuild -project PadLink.xcodeproj -scheme PadLink -configuration Release -derivedDataPath build build
ditto build/Build/Products/Release/PadLink.app /Applications/PadLink.app && open /Applications/PadLink.app

# iPhone: release derle, bağlı (kablolu ya da kablosuz) cihaza yükle
cd ../mobile && flutter build ios --release && flutter install --release
```

- Menüden **Girişte başlat**'ı açın; Mac açılınca PadLink kendiliğinden çalışır.
- PIN saklanır ve yeniden başlatmalarda değişmez; iPhone kayıtlı PIN'le kendiliğinden bağlanır. **Yeni PIN oluştur** eski eşleşmeyi düşürür.
- Erişilebilirlik izninin yeniden derlemelerde korunması için `mac/project.yml`'de `CODE_SIGN_IDENTITY: "Apple Development"` ve `DEVELOPMENT_TEAM: <team id'niz>` yapıp `xcodegen`'i tekrar çalıştırın.
- iOS geliştirici profili süresi dolunca (ücretli hesapta ~1 yıl, ücretsizde 7 gün) uygulama açılmaz; yukarıdaki iPhone adımını tekrarlayın.

İkonlar `tools/make_icons.py` ile üretilir (Pillow gerekir): `python3 tools/make_icons.py`.

## Hareketler

| Hareket | Sonuç |
|---|---|
| 1 parmak kaydır | İmleç (ivmeli) |
| 1 parmak dokun | Sol tık (art arda = çift tık) |
| 2 parmak dokun | Sağ tık |
| 2 parmak kaydır | Scroll (doğal yön ayarlanabilir) |
| Dokun, hemen tekrar dokunup kaydır | Sürükle-bırak |
| 3 parmak yukarı / aşağı | Mission Control / uygulamanın pencereleri |
| 3 parmak sola / sağa | Masaüstleri arasında geçiş |
| ⌨︎ butonu | Klavye; Enter/Backspace özel tuş, Tab/Esc araç çubuğunda |

Ayarlar (⚙︎): imleç hassasiyeti, scroll hızı, doğal kaydırma, pad yönü, cihaz adı.

**Pad yönü:** Ekran hep dikeydir. Telefonu yan tutuyorsanız üst bardaki döndürme düğmesiyle (ya da Ayarlar'dan) yönü seçin; imleç, kaydırma ve üç parmak hareketleri size göre döner.

Üç parmak hareketleri macOS'in varsayılan Mission Control kısayollarını (⌃↑ ⌃↓ ⌃← ⌃→) kullanır; *Sistem Ayarları → Klavye → Klavye Kısayolları → Mission Control*'da açık olmalıdır.

## Protokol

UDP **50505**, Bonjour `_padlink._udp`. Her datagram tek bir kompakt JSON nesnesi:

```
{"t":"hello","pin":"1234","n":"iPhone"}   → {"t":"hello","ok":true,"n":"Mac adı"}
{"t":"move","dx":3.5,"dy":-1.25}
{"t":"click","b":"left"|"right"}
{"t":"down","b":"left"} / {"t":"up","b":"left"}
{"t":"scroll","dx":0,"dy":12.5}
{"t":"text","s":"merhaba ğüşiöç"}
{"t":"key","k":"enter"|"backspace"|"tab"|"esc"}
{"t":"swipe","d":"up"|"down"|"left"|"right"}   (3 parmak)
{"t":"ping"} → {"t":"pong"}               (1 sn aralıkla; 3 sn sessizlik = koptu)
```

**Neden JSON, binary değil?** Hareketler 8 ms'lik pencerelerde birleştirildiği için en fazla ~125 paket/sn gider; bir `move` paketi ~35 bayt. Binary format bayt kazandırır ama yerel Wi‑Fi'de gecikmeye ölçülebilir etkisi yoktur, buna karşın JSON okunabilir, `nc -u` ile elle test edilebilir ve iki tarafta da ek kod gerektirmez.

**Eşleştirme:** `hello` doğru PIN'i taşıyınca Mac o IP'yi kabul eder; diğer IP'lerden gelen `hello` dışındaki her paket yok sayılır. Aynı IP'den 5 hatalı PIN → 60 sn kilit. Not: Bu yerel ağ için basit bir eşleştirmedir, şifreleme yoktur.

## Testler

```sh
cd mobile && flutter analyze && flutter test   # hareket tanıma birim testleri
```

Mac tarafını iPhone'suz kontrol etmek için (uygulama açıkken):

```sh
dns-sd -B _padlink._udp            # Bonjour yayını görünmeli
echo -n '{"t":"hello","pin":"<PIN>","n":"nc"}' | nc -u -w1 127.0.0.1 50505
```

## Lisans

[MIT](LICENSE)
