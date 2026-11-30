// App Store ekran görüntüleri için uygulamayı gerçek durumlara getirir.
// Doğrudan değil, tools/store_screenshots.sh ile çalıştırılır: test her durumda
// "PADLINK_SHOT <ad>" yazar ve bekler; script o anda simülatörün ekranını alır.
//
// Gerçek bir Mac uygulamasına bağlanır (MAC_HOST / MAC_PIN). Parmaklar "iptal"
// ile kaldırılır, böylece Mac'e tık gönderilmez; klavyede bir şey yazılmaz.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:padlink/gestures/trackpad_gestures.dart';
import 'package:padlink/main.dart';
import 'package:padlink/services/connection_service.dart';
import 'package:padlink/services/discovery_service.dart';
import 'package:padlink/services/settings_service.dart';

const _host = String.fromEnvironment('MAC_HOST', defaultValue: '127.0.0.1');
const _pin = String.fromEnvironment('MAC_PIN');

/// Görüntülerde gerçek bilgisayar adı yerine gösterilen ad.
const _displayMacName = 'MacBook Air';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  /// Gerçek zamanda bekler; animasyonlar motorun kendi kareleriyle tamamlanır.
  Future<void> settle(WidgetTester tester, [int ms = 800]) async {
    await tester.pump();
    await Future<void>.delayed(Duration(milliseconds: ms));
    await tester.pump();
  }

  /// Dokunuşu "cihaz" kaynaklı gönderir: uygulama gerçek parmak gibi işler,
  /// test bağlamı üstüne artı işareti çizmez. Parmak "iptal" ile kalkar (tık yok).
  void touch(int pointer, Offset position, {required bool down}) {
    binding.handlePointerEventForSource(
      down
          ? PointerDownEvent(pointer: pointer, position: position)
          : PointerCancelEvent(pointer: pointer, position: position),
    );
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await settle(tester);
    // ignore: avoid_print
    print('PADLINK_SHOT $name');
    await settle(tester, 2500);
  }

  testWidgets('store screenshots', (tester) async {
    expect(_pin, hasLength(4), reason: 'MAC_PIN gerekli');
    // Binding bu ayarın test gövdesi bitmeden eski haline dönmesini şart koşar.
    binding.shouldPropagateDevicePointerEvents = true;
    try {
      final settings = await SettingsService.load();
      settings
        ..padOrientation = PadOrientation.portrait
        ..deviceName = 'iPhone'
        ..saveLastConnection(host: _host, macName: _displayMacName, pin: _pin);
      final connection = ConnectionService();
      final discovery = DiscoveryService()..start();

      await tester.pumpWidget(PadLinkApp(settings: settings, connection: connection, discovery: discovery));
      for (var i = 0; i < 100 && connection.status != LinkStatus.connected; i++) {
        await settle(tester, 100);
      }
      expect(connection.status, LinkStatus.connected, reason: 'Mac uygulaması açık mı, PIN doğru mu?');
      connection.macName = _displayMacName;
      // ignore: invalid_use_of_protected_member, invalid_use_of_visible_for_testing_member
      connection.notifyListeners();

      final pad = tester.getRect(find.byType(CustomPaint).last);

      // 1. İki parmak yüzeyde, kullanım ipucu görünür.
      final p1 = pad.center + const Offset(-70, -40), p2 = pad.center + const Offset(60, 30);
      touch(1, p1, down: true);
      touch(2, p2, down: true);
      await shot(tester, '1-trackpad');
      touch(1, p1, down: false);
      touch(2, p2, down: false);

      // 2. Yatay tutuş: yön oku sağ kenarda.
      settings.padOrientation = PadOrientation.landscapePortRight;
      final p3 = pad.center + const Offset(20, 60);
      touch(3, p3, down: true);
      await shot(tester, '2-landscape');
      touch(3, p3, down: false);
      settings.padOrientation = PadOrientation.portrait;

      // 3. Klavye açık (hiçbir şey yazılmaz).
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await shot(tester, '3-keyboard');
      FocusManager.instance.primaryFocus?.unfocus();
      await settle(tester);

      // 4–5. Ayarlar ve hareket listesi.
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await shot(tester, '4-settings');
      await tester.scrollUntilVisible(
        find.byIcon(Icons.swap_horiz_rounded),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await shot(tester, '5-gestures');
    } finally {
      binding.shouldPropagateDevicePointerEvents = false;
    }
  });
}
