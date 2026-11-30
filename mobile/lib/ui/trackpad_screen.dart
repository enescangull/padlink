import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../gestures/trackpad_gestures.dart';
import '../l10n/app_localizations.dart';
import '../services/connection_service.dart';
import '../services/discovery_service.dart';
import '../services/settings_service.dart';
import 'connect_sheet.dart';
import 'keyboard_input.dart';
import 'pad_orientation_labels.dart';
import 'settings_screen.dart';
import 'status_indicator.dart';
import 'trackpad_surface.dart';

class TrackpadScreen extends StatefulWidget {
  const TrackpadScreen({
    super.key,
    required this.connection,
    required this.discovery,
    required this.settings,
  });

  final ConnectionService connection;
  final DiscoveryService discovery;
  final SettingsService settings;

  @override
  State<TrackpadScreen> createState() => _TrackpadScreenState();
}

class _TrackpadScreenState extends State<TrackpadScreen> {
  late final TrackpadGestures _gestures = TrackpadGestures(
    onMove: widget.connection.addMove,
    onScroll: widget.connection.addScroll,
    onClick: (button) {
      HapticFeedback.lightImpact();
      widget.connection.click(button.name);
    },
    onDragStart: () {
      HapticFeedback.mediumImpact();
      _dragging.value = true;
      widget.connection.buttonDown();
    },
    onSwipe: (direction) {
      HapticFeedback.mediumImpact();
      widget.connection.swipe(direction.name);
    },
    onDragEnd: () {
      HapticFeedback.lightImpact();
      _dragging.value = false;
      widget.connection.buttonUp();
    },
  );
  final _keyboardFocus = FocusNode();
  final _dragging = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    _applySettings();
    widget.settings.addListener(_applySettings);
    widget.discovery.addListener(_onDiscoveryChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoConnect());
  }

  @override
  void dispose() {
    widget.settings.removeListener(_applySettings);
    widget.discovery.removeListener(_onDiscoveryChanged);
    _keyboardFocus.dispose();
    _dragging.dispose();
    super.dispose();
  }

  void _applySettings() {
    _gestures
      ..sensitivity = widget.settings.sensitivity
      ..scrollSpeed = widget.settings.scrollSpeed
      ..naturalScroll = widget.settings.naturalScroll
      ..orientation = widget.settings.padOrientation;
  }

  /// Dikey → Yatay (giriş sağda) → Yatay (giriş solda) → Dikey.
  void _cycleOrientation() {
    final values = PadOrientation.values;
    final next = values[(widget.settings.padOrientation.index + 1) % values.length];
    widget.settings.padOrientation = next;
    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(AppLocalizations.of(context)
            .padOrientationValue(padOrientationLabel(AppLocalizations.of(context), next))),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(milliseconds: 1500),
      ));
  }

  /// Kayıtlı Mac Bonjour'da farklı bir IP ile görünürse (DHCP değişimi) oraya geç.
  void _onDiscoveryChanged() {
    final s = widget.settings;
    final name = s.lastMacName, pin = s.lastPin;
    final status = widget.connection.status;
    if (name == null || pin == null || status == LinkStatus.connected || status == LinkStatus.wrongPin) {
      return;
    }
    final mac = widget.discovery.macs.where((m) => m.name == name).firstOrNull;
    if (mac == null || mac.host == s.lastHost) return;
    s.saveLastConnection(host: mac.host, macName: name, pin: pin);
    widget.connection
        .connect(mac.host, port: mac.port, pin: pin, name: name, deviceName: s.deviceName)
        .ignore();
  }

  /// Kayıtlı Mac varsa ona bağlan, yoksa bağlantı sayfasını aç.
  Future<void> _autoConnect() async {
    final s = widget.settings;
    final host = s.lastHost, pin = s.lastPin;
    if (host != null && pin != null) {
      try {
        await widget.connection.connect(host, pin: pin, name: s.lastMacName, deviceName: s.deviceName);
        return;
      } catch (_) {
        // Kayıtlı adres çözülemedi; kullanıcıya sor.
      }
    }
    if (mounted) _openConnectSheet();
  }

  void _openConnectSheet() => ConnectSheet.show(context,
      discovery: widget.discovery, connection: widget.connection, settings: widget.settings);

  @override
  Widget build(BuildContext context) {
    final iconColor = Theme.of(context).colorScheme.onSurfaceVariant;
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
            child: Row(children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusIndicator(connection: widget.connection, onTap: _openConnectSheet),
                ),
              ),
              KeyboardInput(connection: widget.connection, focusNode: _keyboardFocus),
              ListenableBuilder(
                listenable: widget.settings,
                builder: (context, _) {
                  final o = widget.settings.padOrientation;
                  return IconButton(
                    tooltip: l.padOrientationValue(padOrientationLabel(l, o)),
                    icon: Icon(padOrientationIcon(o),
                        color: o == PadOrientation.portrait ? iconColor : Theme.of(context).colorScheme.primary),
                    onPressed: _cycleOrientation,
                  );
                },
              ),
              IconButton(
                tooltip: l.keyboard,
                icon: Icon(Icons.keyboard_outlined, color: iconColor),
                onPressed: _keyboardFocus.requestFocus,
              ),
              IconButton(
                tooltip: l.settings,
                icon: Icon(Icons.settings_outlined, color: iconColor),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SettingsScreen(settings: widget.settings))),
              ),
            ]),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: ListenableBuilder(
                listenable: widget.settings,
                builder: (context, _) => TrackpadSurface(
                  gestures: _gestures,
                  connection: widget.connection,
                  dragging: _dragging,
                  orientation: widget.settings.padOrientation,
                  onConnect: _openConnectSheet,
                ),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: _keyboardFocus,
            builder: (context, _) => _keyboardFocus.hasFocus
                ? KeyboardToolbar(connection: widget.connection, onClose: _keyboardFocus.unfocus)
                : const SizedBox.shrink(),
          ),
        ]),
      ),
    );
  }
}
