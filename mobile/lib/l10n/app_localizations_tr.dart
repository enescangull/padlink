// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get connectTitle => 'Mac\'e bağlan';

  @override
  String get connectSubtitle =>
      'PIN, Mac menü çubuğundaki PadLink simgesine tıklayınca görünür.';

  @override
  String get errorPinRejected =>
      'Mac PIN\'i reddetti. Menü çubuğundaki güncel PIN\'i girin.';

  @override
  String get errorEnterIp => 'Mac\'in IP adresini girin.';

  @override
  String get errorPickMac => 'Listeden bir Mac seçin.';

  @override
  String get errorPinLength => 'PIN 4 haneli olmalı.';

  @override
  String get errorWrongPin =>
      'PIN yanlış. Mac menü çubuğundaki PIN\'i kontrol edin (5 hatalı denemede 1 dk beklemeniz gerekir).';

  @override
  String get errorNoResponse =>
      'Mac yanıt vermedi. Mac uygulaması açık mı, iki cihaz aynı Wi‑Fi\'de mi? Arka planda denemeye devam ediliyor.';

  @override
  String errorUnreachable(String host) {
    return '\"$host\" adresine ulaşılamadı. Adresi kontrol edin.';
  }

  @override
  String get connecting => 'Bağlanıyor…';

  @override
  String get connect => 'Bağlan';

  @override
  String get macNotFound => 'Mac bulunamadı';

  @override
  String get searchingLocalNetwork => 'Yerel ağda aranıyor…';

  @override
  String get macNotFoundHint =>
      'iPhone ve Mac aynı Wi‑Fi\'de mi? iPhone Ayarlar → Gizlilik ve Güvenlik → Yerel Ağ → PadLink açık olmalı.';

  @override
  String get searchingHint =>
      'Mac\'te PadLink uygulamasının açık olduğundan emin olun.';

  @override
  String get connectByIp => 'Listede yok mu? IP ile bağlan';

  @override
  String get macIpLabel => 'Mac IP adresi';

  @override
  String get macIpHelper => 'Mac Terminal\'de: ipconfig getifaddr en0';

  @override
  String get waitingForMac => 'Mac\'in yanıtı bekleniyor.';

  @override
  String get connectionLost => 'Bağlantı koptu';

  @override
  String get connectionLostHint =>
      'Aynı Wi‑Fi\'de olduğunuzdan ve Mac uygulamasının açık olduğundan emin olun. Yeniden deneniyor…';

  @override
  String get wrongPin => 'PIN yanlış';

  @override
  String get wrongPinHint => 'Mac menü çubuğundaki güncel PIN\'i girin.';

  @override
  String get connectToMac => 'Bir Mac\'e bağlanın';

  @override
  String get connectToMacHint =>
      'Mac\'te PadLink\'i açın, sonra buradan seçin.';

  @override
  String get usageHint => 'Dokun: tık  ·  İki parmak: kaydır, sağ tık';

  @override
  String get pickMac => 'Mac seç';

  @override
  String get enterPin => 'PIN\'i gir';

  @override
  String get connectionSettings => 'Bağlantı ayarları';

  @override
  String get connected => 'Bağlı';

  @override
  String get noMacSelected => 'Mac seçilmedi';

  @override
  String statusSemantics(String status) {
    return 'Bağlantı: $status. Bağlantı ayarlarını açar.';
  }

  @override
  String get orientationPortrait => 'Dikey';

  @override
  String get orientationPortRight => 'Yatay · şarj girişi sağda';

  @override
  String get orientationPortLeft => 'Yatay · şarj girişi solda';

  @override
  String padOrientationValue(String orientation) {
    return 'Pad yönü: $orientation';
  }

  @override
  String get keyboard => 'Klavye';

  @override
  String get hideKeyboard => 'Klavyeyi kapat';

  @override
  String get settings => 'Ayarlar';

  @override
  String get settingsCursor => 'İmleç';

  @override
  String get settingsSensitivity => 'Hassasiyet';

  @override
  String get settingsScrolling => 'Kaydırma';

  @override
  String get settingsSpeed => 'Hız';

  @override
  String get settingsNaturalScroll => 'Doğal kaydırma';

  @override
  String get settingsNaturalScrollHint => 'İçerik parmaklarınızı takip eder';

  @override
  String get settingsPadOrientation => 'Pad yönü';

  @override
  String get settingsPadOrientationHint =>
      'Ekran hep dikey kalır; yan tuttuğunuzda imleç ve kaydırma size göre döner. Ana ekrandaki döndürme düğmesiyle de değiştirebilirsiniz.';

  @override
  String get settingsDevice => 'Cihaz';

  @override
  String get settingsDeviceName => 'Cihaz adı';

  @override
  String get settingsDeviceNameHint =>
      'Mac menüsünde görünür; bir sonraki bağlantıda gönderilir.';

  @override
  String get settingsGestures => 'Hareketler';

  @override
  String get gestureOneFingerSlide => 'Bir parmakla kaydır';

  @override
  String get gestureOneFingerSlideHint => 'İmleci hareket ettirir';

  @override
  String get gestureOneFingerTap => 'Bir parmakla dokun';

  @override
  String get gestureOneFingerTapHint => 'Sol tık · art arda iki kez: çift tık';

  @override
  String get gestureTwoFingerTap => 'İki parmakla dokun';

  @override
  String get gestureTwoFingerTapHint => 'Sağ tık';

  @override
  String get gestureTwoFingerSlide => 'İki parmakla kaydır';

  @override
  String get gestureTwoFingerSlideHint => 'Sayfayı kaydırır';

  @override
  String get gestureDrag => 'Dokun, hemen tekrar dokunup kaydır';

  @override
  String get gestureDragHint => 'Sürükle-bırak · parmağı kaldırınca bırakır';

  @override
  String get gestureThreeUp => 'Üç parmakla yukarı';

  @override
  String get gestureThreeDown => 'Üç parmakla aşağı';

  @override
  String get gestureThreeDownHint => 'Uygulamanın pencereleri';

  @override
  String get gestureThreeSideways => 'Üç parmakla sola / sağa';

  @override
  String get gestureThreeSidewaysHint =>
      'Masaüstleri ve tam ekran uygulamalar arasında geçiş';
}
