import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'l10n/app_localizations.dart';
import 'services/connection_service.dart';
import 'services/discovery_service.dart';
import 'services/settings_service.dart';
import 'ui/theme.dart';
import 'ui/trackpad_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await SettingsService.load();
  final connection = ConnectionService();
  final discovery = DiscoveryService()..start();

  // Ekran hep dikey; yan tutuşta pad yönü ayardan döndürülür (PadOrientation).
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // iOS uygulamayı askıya alınca UDP soketi geçersizleşebilir: dönüşte yenile.
  // Keşif de yeniden başlar (ör. kullanıcı Ayarlar'dan Yerel Ağ iznini yeni verdiyse).
  AppLifecycleListener(onResume: () {
    connection.resume();
    discovery.restart();
  });

  runApp(PadLinkApp(settings: settings, connection: connection, discovery: discovery));
}

class PadLinkApp extends StatelessWidget {
  const PadLinkApp({
    super.key,
    required this.settings,
    required this.connection,
    required this.discovery,
  });

  final SettingsService settings;
  final ConnectionService connection;
  final DiscoveryService discovery;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PadLink',
      debugShowCheckedModeBanner: false,
      // Cihaz dili desteklenmiyorsa ilk dil (İngilizce) kullanılır.
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: buildTheme(),
      home: TrackpadScreen(connection: connection, discovery: discovery, settings: settings),
    );
  }
}
