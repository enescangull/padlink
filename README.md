# PadLink

**English** · [Türkçe](README.tr.md)

Use your iPhone as a wireless trackpad for your Mac.

> Available in English and Turkish (follows your device language).

```
padlink/
  mobile/   Flutter app (iOS)
  mac/      Swift + SwiftUI menu bar app (macOS 26+)
```

## Download

**iPhone:** install via TestFlight — **[https://testflight.apple.com/join/acxFysvQ](https://testflight.apple.com/join/acxFysvQ)** (needs the free [TestFlight](https://apps.apple.com/app/testflight/id899247664) app).

**Mac:** with Homebrew:

```sh
brew tap enescangull/tap
brew trust enescangull/tap
brew install --cask padlink
```

Or manually: **[Latest release](https://github.com/enescangull/padlink/releases/latest)** → `PadLink-macOS.zip` (universal, macOS 26+). Signed and notarized — unzip, move to `/Applications`, open.

## Requirements

- Apple Silicon Mac, macOS 26+, recent Xcode
- Flutter (stable)
- iPhone and Mac on the **same Wi‑Fi network**

## 1. Mac app

```sh
cd mac
brew install xcodegen && xcodegen      # generates PadLink.xcodeproj from project.yml
open PadLink.xcodeproj                 # run with ⌘R
```

or from the command line:

```sh
xcodebuild -project PadLink.xcodeproj -scheme PadLink -derivedDataPath build build
open build/Build/Products/Debug/PadLink.app
```

The app doesn't appear in the Dock; a hand icon shows up in the menu bar. The menu shows the **PIN**, status and connected device.
Don't edit `.xcodeproj` by hand — make changes in `project.yml` and run `xcodegen` again.

Signing defaults to "Sign to Run Locally" (ad-hoc). App Sandbox is off (required to post CGEvents).

## 2. iPhone app

Easiest: install from [TestFlight](https://testflight.apple.com/join/acxFysvQ). To build from source instead:

```sh
cd mobile
flutter pub get
open ios/Runner.xcworkspace
```

In Xcode:

1. **Runner** target → **Signing & Capabilities** → pick your own Apple ID as *Team* (make the Bundle Identifier unique if needed, e.g. `com.yourname.padlink`).
2. Connect your iPhone with a cable, select it at the top, press ⌘R.
3. On first install, on the iPhone: **Settings → General → VPN & Device Management** → trust the developer certificate. On iOS 16+, **Settings → Privacy & Security → Developer Mode** must be on.

After that you can also use `flutter run` (with the device connected). For smooth use, `flutter run --release`.

## 3. Granting permissions

1. **Open the Mac app.** On first launch it asks for Accessibility permission → **System Settings → Privacy & Security → Accessibility** → enable *PadLink*. (The "Open Accessibility settings…" menu item opens the same page; once granted the menu shows "granted ✓".)
2. If macOS asks about finding devices on the local network, click **Allow**.
3. **Open the iPhone app** → **Allow** the Local Network prompt (without it Bonjour discovery and UDP won't work; change it later in *Settings → Privacy → Local Network → PadLink*).
4. On the iPhone, pick your Mac from the list (or type its IP), enter the **4‑digit PIN** shown in the Mac menu → **Connect**.

The connection is remembered and reconnects automatically. If the Mac's IP changes, the new address is found via Bonjour.

> ⚠️ **With ad-hoc signing, Accessibility permission may reset every time the Mac app is rebuilt.** If the cursor doesn't move: remove *PadLink* from the Accessibility list with **−**, restart the app and add/enable it again. To avoid this, see [Everyday setup](#everyday-setup).

## Everyday setup

```sh
# Mac: build release, install to /Applications
cd mac && xcodegen
xcodebuild -project PadLink.xcodeproj -scheme PadLink -configuration Release -derivedDataPath build build
ditto build/Build/Products/Release/PadLink.app /Applications/PadLink.app && open /Applications/PadLink.app

# iPhone: build release, install on the connected (wired or wireless) device
cd ../mobile && flutter build ios --release && flutter install --release
```

- Turn on **Launch at login** in the menu; PadLink starts with your Mac.
- The PIN is stored and survives restarts; the iPhone reconnects with the saved PIN. **Generate new PIN** drops the existing pairing.
- To keep Accessibility permission across rebuilds, set `CODE_SIGN_IDENTITY: "Apple Development"` and `DEVELOPMENT_TEAM: <your team id>` in `mac/project.yml` and re-run `xcodegen`.
- When the iOS developer profile expires (~1 year on a paid account, 7 days on a free one) the app won't open; repeat the iPhone step above.

Icons are generated with `tools/make_icons.py` (requires Pillow): `python3 tools/make_icons.py`.

## Gestures

| Gesture | Action |
|---|---|
| 1‑finger slide | Cursor (with acceleration) |
| 1‑finger tap | Left click (repeat = double click) |
| 2‑finger tap | Right click |
| 2‑finger slide | Scroll (natural direction configurable) |
| Tap, then tap again and slide | Drag and drop |
| 3 fingers up / down | Mission Control / App windows |
| 3 fingers left / right | Switch desktops |
| ⌨︎ button | Keyboard; Enter/Backspace are special keys, Tab/Esc in the toolbar |

Settings (⚙︎): cursor sensitivity, scroll speed, natural scrolling, pad orientation, device name.

**Pad orientation:** The screen is always portrait. If you hold the phone sideways, pick the orientation with the rotate button in the top bar (or in Settings); cursor, scroll and three‑finger gestures rotate accordingly.

Three‑finger gestures use macOS's default Mission Control shortcuts (⌃↑ ⌃↓ ⌃← ⌃→); they must be enabled in *System Settings → Keyboard → Keyboard Shortcuts → Mission Control*.

## Protocol

UDP **50505**, Bonjour `_padlink._udp`. Each datagram is a single compact JSON object:

```
{"t":"hello","pin":"1234","n":"iPhone"}   → {"t":"hello","ok":true,"n":"Mac name"}
{"t":"move","dx":3.5,"dy":-1.25}
{"t":"click","b":"left"|"right"}
{"t":"down","b":"left"} / {"t":"up","b":"left"}
{"t":"scroll","dx":0,"dy":12.5}
{"t":"text","s":"hello ğüşiöç"}
{"t":"key","k":"enter"|"backspace"|"tab"|"esc"}
{"t":"swipe","d":"up"|"down"|"left"|"right"}   (3 fingers)
{"t":"ping"} → {"t":"pong"}               (every 1 s; 3 s of silence = disconnected)
```

**Why JSON, not binary?** Movements are coalesced into 8 ms windows, so at most ~125 packets/s are sent; a `move` packet is ~35 bytes. A binary format would save bytes but has no measurable effect on latency over local Wi‑Fi, whereas JSON is readable, testable by hand with `nc -u`, and needs no extra code on either side.

**Pairing:** When a `hello` carries the correct PIN, the Mac accepts that IP; every packet other than `hello` from other IPs is ignored. 5 wrong PINs from the same IP → 60 s lockout.

> ⚠️ This is simple pairing for a local network. **Traffic is not encrypted** — keystrokes sent from the keyboard travel in plain text. Use it on networks you trust.

## Tests

```sh
cd mobile && flutter analyze && flutter test   # gesture recognition unit tests
```

To check the Mac side without an iPhone (with the app running):

```sh
dns-sd -B _padlink._udp            # the Bonjour service should show up
echo -n '{"t":"hello","pin":"<PIN>","n":"nc"}' | nc -u -w1 127.0.0.1 50505
```

## License

[MIT](LICENSE)
