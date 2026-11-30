import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @connectTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to Mac'**
  String get connectTitle;

  /// No description provided for @connectSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The PIN appears when you click the PadLink icon in the Mac menu bar.'**
  String get connectSubtitle;

  /// No description provided for @errorPinRejected.
  ///
  /// In en, this message translates to:
  /// **'The Mac rejected the PIN. Enter the current PIN from the menu bar.'**
  String get errorPinRejected;

  /// No description provided for @errorEnterIp.
  ///
  /// In en, this message translates to:
  /// **'Enter the Mac\'s IP address.'**
  String get errorEnterIp;

  /// No description provided for @errorPickMac.
  ///
  /// In en, this message translates to:
  /// **'Pick a Mac from the list.'**
  String get errorPickMac;

  /// No description provided for @errorPinLength.
  ///
  /// In en, this message translates to:
  /// **'The PIN must be 4 digits.'**
  String get errorPinLength;

  /// No description provided for @errorWrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN. Check the PIN in the Mac menu bar (after 5 wrong attempts you have to wait 1 minute).'**
  String get errorWrongPin;

  /// No description provided for @errorNoResponse.
  ///
  /// In en, this message translates to:
  /// **'The Mac didn\'t respond. Is the Mac app open, and are both devices on the same Wi‑Fi? Still trying in the background.'**
  String get errorNoResponse;

  /// No description provided for @errorUnreachable.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach \"{host}\". Check the address.'**
  String errorUnreachable(String host);

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get connecting;

  /// No description provided for @connect.
  ///
  /// In en, this message translates to:
  /// **'Connect'**
  String get connect;

  /// No description provided for @macNotFound.
  ///
  /// In en, this message translates to:
  /// **'No Mac found'**
  String get macNotFound;

  /// No description provided for @searchingLocalNetwork.
  ///
  /// In en, this message translates to:
  /// **'Searching the local network…'**
  String get searchingLocalNetwork;

  /// No description provided for @macNotFoundHint.
  ///
  /// In en, this message translates to:
  /// **'Are the iPhone and Mac on the same Wi‑Fi? On the iPhone, Settings → Privacy & Security → Local Network → PadLink must be on.'**
  String get macNotFoundHint;

  /// No description provided for @searchingHint.
  ///
  /// In en, this message translates to:
  /// **'Make sure the PadLink app is open on your Mac.'**
  String get searchingHint;

  /// No description provided for @connectByIp.
  ///
  /// In en, this message translates to:
  /// **'Not listed? Connect by IP'**
  String get connectByIp;

  /// No description provided for @macIpLabel.
  ///
  /// In en, this message translates to:
  /// **'Mac IP address'**
  String get macIpLabel;

  /// No description provided for @macIpHelper.
  ///
  /// In en, this message translates to:
  /// **'In Terminal on the Mac: ipconfig getifaddr en0'**
  String get macIpHelper;

  /// No description provided for @waitingForMac.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the Mac to respond.'**
  String get waitingForMac;

  /// No description provided for @connectionLost.
  ///
  /// In en, this message translates to:
  /// **'Connection lost'**
  String get connectionLost;

  /// No description provided for @connectionLostHint.
  ///
  /// In en, this message translates to:
  /// **'Make sure you\'re on the same Wi‑Fi and the Mac app is open. Retrying…'**
  String get connectionLostHint;

  /// No description provided for @wrongPin.
  ///
  /// In en, this message translates to:
  /// **'Wrong PIN'**
  String get wrongPin;

  /// No description provided for @wrongPinHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the current PIN from the Mac menu bar.'**
  String get wrongPinHint;

  /// No description provided for @connectToMac.
  ///
  /// In en, this message translates to:
  /// **'Connect to a Mac'**
  String get connectToMac;

  /// No description provided for @connectToMacHint.
  ///
  /// In en, this message translates to:
  /// **'Open PadLink on your Mac, then pick it here.'**
  String get connectToMacHint;

  /// No description provided for @usageHint.
  ///
  /// In en, this message translates to:
  /// **'Tap: click  ·  Two fingers: scroll, right-click'**
  String get usageHint;

  /// No description provided for @pickMac.
  ///
  /// In en, this message translates to:
  /// **'Choose Mac'**
  String get pickMac;

  /// No description provided for @enterPin.
  ///
  /// In en, this message translates to:
  /// **'Enter PIN'**
  String get enterPin;

  /// No description provided for @connectionSettings.
  ///
  /// In en, this message translates to:
  /// **'Connection settings'**
  String get connectionSettings;

  /// No description provided for @connected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get connected;

  /// No description provided for @noMacSelected.
  ///
  /// In en, this message translates to:
  /// **'No Mac selected'**
  String get noMacSelected;

  /// No description provided for @statusSemantics.
  ///
  /// In en, this message translates to:
  /// **'Connection: {status}. Opens connection settings.'**
  String statusSemantics(String status);

  /// No description provided for @orientationPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get orientationPortrait;

  /// No description provided for @orientationPortRight.
  ///
  /// In en, this message translates to:
  /// **'Landscape · charging port on the right'**
  String get orientationPortRight;

  /// No description provided for @orientationPortLeft.
  ///
  /// In en, this message translates to:
  /// **'Landscape · charging port on the left'**
  String get orientationPortLeft;

  /// No description provided for @padOrientationValue.
  ///
  /// In en, this message translates to:
  /// **'Pad orientation: {orientation}'**
  String padOrientationValue(String orientation);

  /// No description provided for @keyboard.
  ///
  /// In en, this message translates to:
  /// **'Keyboard'**
  String get keyboard;

  /// No description provided for @hideKeyboard.
  ///
  /// In en, this message translates to:
  /// **'Hide keyboard'**
  String get hideKeyboard;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @settingsCursor.
  ///
  /// In en, this message translates to:
  /// **'Cursor'**
  String get settingsCursor;

  /// No description provided for @settingsSensitivity.
  ///
  /// In en, this message translates to:
  /// **'Sensitivity'**
  String get settingsSensitivity;

  /// No description provided for @settingsScrolling.
  ///
  /// In en, this message translates to:
  /// **'Scrolling'**
  String get settingsScrolling;

  /// No description provided for @settingsSpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get settingsSpeed;

  /// No description provided for @settingsNaturalScroll.
  ///
  /// In en, this message translates to:
  /// **'Natural scrolling'**
  String get settingsNaturalScroll;

  /// No description provided for @settingsNaturalScrollHint.
  ///
  /// In en, this message translates to:
  /// **'Content follows your fingers'**
  String get settingsNaturalScrollHint;

  /// No description provided for @settingsPadOrientation.
  ///
  /// In en, this message translates to:
  /// **'Pad orientation'**
  String get settingsPadOrientation;

  /// No description provided for @settingsPadOrientationHint.
  ///
  /// In en, this message translates to:
  /// **'The screen always stays portrait; when you hold the phone sideways, the cursor and scrolling rotate to match. You can also change this with the rotate button on the main screen.'**
  String get settingsPadOrientationHint;

  /// No description provided for @settingsDevice.
  ///
  /// In en, this message translates to:
  /// **'Device'**
  String get settingsDevice;

  /// No description provided for @settingsDeviceName.
  ///
  /// In en, this message translates to:
  /// **'Device name'**
  String get settingsDeviceName;

  /// No description provided for @settingsDeviceNameHint.
  ///
  /// In en, this message translates to:
  /// **'Shown in the Mac menu; sent on the next connection.'**
  String get settingsDeviceNameHint;

  /// No description provided for @settingsGestures.
  ///
  /// In en, this message translates to:
  /// **'Gestures'**
  String get settingsGestures;

  /// No description provided for @gestureOneFingerSlide.
  ///
  /// In en, this message translates to:
  /// **'Slide with one finger'**
  String get gestureOneFingerSlide;

  /// No description provided for @gestureOneFingerSlideHint.
  ///
  /// In en, this message translates to:
  /// **'Moves the cursor'**
  String get gestureOneFingerSlideHint;

  /// No description provided for @gestureOneFingerTap.
  ///
  /// In en, this message translates to:
  /// **'Tap with one finger'**
  String get gestureOneFingerTap;

  /// No description provided for @gestureOneFingerTapHint.
  ///
  /// In en, this message translates to:
  /// **'Left click · tap twice: double-click'**
  String get gestureOneFingerTapHint;

  /// No description provided for @gestureTwoFingerTap.
  ///
  /// In en, this message translates to:
  /// **'Tap with two fingers'**
  String get gestureTwoFingerTap;

  /// No description provided for @gestureTwoFingerTapHint.
  ///
  /// In en, this message translates to:
  /// **'Right click'**
  String get gestureTwoFingerTapHint;

  /// No description provided for @gestureTwoFingerSlide.
  ///
  /// In en, this message translates to:
  /// **'Slide with two fingers'**
  String get gestureTwoFingerSlide;

  /// No description provided for @gestureTwoFingerSlideHint.
  ///
  /// In en, this message translates to:
  /// **'Scrolls the page'**
  String get gestureTwoFingerSlideHint;

  /// No description provided for @gestureDrag.
  ///
  /// In en, this message translates to:
  /// **'Tap, then tap again and slide'**
  String get gestureDrag;

  /// No description provided for @gestureDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag and drop · lift your finger to drop'**
  String get gestureDragHint;

  /// No description provided for @gestureThreeUp.
  ///
  /// In en, this message translates to:
  /// **'Three fingers up'**
  String get gestureThreeUp;

  /// No description provided for @gestureThreeDown.
  ///
  /// In en, this message translates to:
  /// **'Three fingers down'**
  String get gestureThreeDown;

  /// No description provided for @gestureThreeDownHint.
  ///
  /// In en, this message translates to:
  /// **'App windows'**
  String get gestureThreeDownHint;

  /// No description provided for @gestureThreeSideways.
  ///
  /// In en, this message translates to:
  /// **'Three fingers left / right'**
  String get gestureThreeSideways;

  /// No description provided for @gestureThreeSidewaysHint.
  ///
  /// In en, this message translates to:
  /// **'Switch between desktops and full-screen apps'**
  String get gestureThreeSidewaysHint;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
