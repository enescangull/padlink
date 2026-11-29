import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../gestures/trackpad_gestures.dart' show PadOrientation;

/// Kalıcı kullanıcı ayarları + son bağlanılan Mac bilgisi.
class SettingsService extends ChangeNotifier {
  SettingsService._(this._prefs);

  static Future<SettingsService> load() async =>
      SettingsService._(await SharedPreferences.getInstance());

  final SharedPreferences _prefs;

  double get sensitivity => _prefs.getDouble('sensitivity') ?? 1.5;
  set sensitivity(double v) => _set(() => _prefs.setDouble('sensitivity', v));

  double get scrollSpeed => _prefs.getDouble('scrollSpeed') ?? 1.0;
  set scrollSpeed(double v) => _set(() => _prefs.setDouble('scrollSpeed', v));

  /// true: içerik parmağı takip eder (macOS "doğal kaydırma").
  bool get naturalScroll => _prefs.getBool('naturalScroll') ?? true;
  set naturalScroll(bool v) => _set(() => _prefs.setBool('naturalScroll', v));

  PadOrientation get padOrientation =>
      PadOrientation.values.asNameMap()[_prefs.getString('padOrientation')] ?? PadOrientation.portrait;
  set padOrientation(PadOrientation v) => _set(() => _prefs.setString('padOrientation', v.name));

  /// Mac menüsünde görünen ad.
  String get deviceName => _prefs.getString('deviceName') ?? 'iPhone';
  set deviceName(String v) => _set(() => _prefs.setString('deviceName', v));

  // --- Son bağlantı (otomatik yeniden bağlanma için) ---
  String? get lastHost => _prefs.getString('lastHost');
  String? get lastMacName => _prefs.getString('lastMacName');
  String? get lastPin => _prefs.getString('lastPin');

  void saveLastConnection({required String host, String? macName, required String pin}) {
    _prefs.setString('lastHost', host);
    _prefs.setString('lastPin', pin);
    macName == null ? _prefs.remove('lastMacName') : _prefs.setString('lastMacName', macName);
  }

  void _set(Future<bool> Function() write) {
    write();
    notifyListeners();
  }
}
