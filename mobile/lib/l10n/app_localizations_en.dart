// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get connectTitle => 'Connect to Mac';

  @override
  String get connectSubtitle =>
      'The PIN appears when you click the PadLink icon in the Mac menu bar.';

  @override
  String get errorPinRejected =>
      'The Mac rejected the PIN. Enter the current PIN from the menu bar.';

  @override
  String get errorEnterIp => 'Enter the Mac\'s IP address.';

  @override
  String get errorPickMac => 'Pick a Mac from the list.';

  @override
  String get errorPinLength => 'The PIN must be 4 digits.';

  @override
  String get errorWrongPin =>
      'Wrong PIN. Check the PIN in the Mac menu bar (after 5 wrong attempts you have to wait 1 minute).';

  @override
  String get errorNoResponse =>
      'The Mac didn\'t respond. Is the Mac app open, and are both devices on the same Wi‑Fi? Still trying in the background.';

  @override
  String errorUnreachable(String host) {
    return 'Couldn\'t reach \"$host\". Check the address.';
  }

  @override
  String get connecting => 'Connecting…';

  @override
  String get connect => 'Connect';

  @override
  String get macNotFound => 'No Mac found';

  @override
  String get searchingLocalNetwork => 'Searching the local network…';

  @override
  String get macNotFoundHint =>
      'Are the iPhone and Mac on the same Wi‑Fi? On the iPhone, Settings → Privacy & Security → Local Network → PadLink must be on.';

  @override
  String get searchingHint => 'Make sure the PadLink app is open on your Mac.';

  @override
  String get connectByIp => 'Not listed? Connect by IP';

  @override
  String get macIpLabel => 'Mac IP address';

  @override
  String get macIpHelper => 'In Terminal on the Mac: ipconfig getifaddr en0';

  @override
  String get waitingForMac => 'Waiting for the Mac to respond.';

  @override
  String get connectionLost => 'Connection lost';

  @override
  String get connectionLostHint =>
      'Make sure you\'re on the same Wi‑Fi and the Mac app is open. Retrying…';

  @override
  String get wrongPin => 'Wrong PIN';

  @override
  String get wrongPinHint => 'Enter the current PIN from the Mac menu bar.';

  @override
  String get connectToMac => 'Connect to a Mac';

  @override
  String get connectToMacHint => 'Open PadLink on your Mac, then pick it here.';

  @override
  String get usageHint => 'Tap: click  ·  Two fingers: scroll, right-click';

  @override
  String get pickMac => 'Choose Mac';

  @override
  String get enterPin => 'Enter PIN';

  @override
  String get connectionSettings => 'Connection settings';

  @override
  String get connected => 'Connected';

  @override
  String get noMacSelected => 'No Mac selected';

  @override
  String statusSemantics(String status) {
    return 'Connection: $status. Opens connection settings.';
  }

  @override
  String get orientationPortrait => 'Portrait';

  @override
  String get orientationPortRight => 'Landscape · charging port on the right';

  @override
  String get orientationPortLeft => 'Landscape · charging port on the left';

  @override
  String padOrientationValue(String orientation) {
    return 'Pad orientation: $orientation';
  }

  @override
  String get keyboard => 'Keyboard';

  @override
  String get hideKeyboard => 'Hide keyboard';

  @override
  String get settings => 'Settings';

  @override
  String get settingsCursor => 'Cursor';

  @override
  String get settingsSensitivity => 'Sensitivity';

  @override
  String get settingsScrolling => 'Scrolling';

  @override
  String get settingsSpeed => 'Speed';

  @override
  String get settingsNaturalScroll => 'Natural scrolling';

  @override
  String get settingsNaturalScrollHint => 'Content follows your fingers';

  @override
  String get settingsPadOrientation => 'Pad orientation';

  @override
  String get settingsPadOrientationHint =>
      'The screen always stays portrait; when you hold the phone sideways, the cursor and scrolling rotate to match. You can also change this with the rotate button on the main screen.';

  @override
  String get settingsDevice => 'Device';

  @override
  String get settingsDeviceName => 'Device name';

  @override
  String get settingsDeviceNameHint =>
      'Shown in the Mac menu; sent on the next connection.';

  @override
  String get settingsGestures => 'Gestures';

  @override
  String get gestureOneFingerSlide => 'Slide with one finger';

  @override
  String get gestureOneFingerSlideHint => 'Moves the cursor';

  @override
  String get gestureOneFingerTap => 'Tap with one finger';

  @override
  String get gestureOneFingerTapHint => 'Left click · tap twice: double-click';

  @override
  String get gestureTwoFingerTap => 'Tap with two fingers';

  @override
  String get gestureTwoFingerTapHint => 'Right click';

  @override
  String get gestureTwoFingerSlide => 'Slide with two fingers';

  @override
  String get gestureTwoFingerSlideHint => 'Scrolls the page';

  @override
  String get gestureDrag => 'Tap, then tap again and slide';

  @override
  String get gestureDragHint => 'Drag and drop · lift your finger to drop';

  @override
  String get gestureThreeUp => 'Three fingers up';

  @override
  String get gestureThreeDown => 'Three fingers down';

  @override
  String get gestureThreeDownHint => 'App windows';

  @override
  String get gestureThreeSideways => 'Three fingers left / right';

  @override
  String get gestureThreeSidewaysHint =>
      'Switch between desktops and full-screen apps';
}
