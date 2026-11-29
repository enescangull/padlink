import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/connection_service.dart';
import '../services/discovery_service.dart';
import '../services/settings_service.dart';

/// Bulunan Mac'leri listeler; elle IP girişi ve PIN alanı sunar.
///
/// Sayfa, Mac PIN'i kabul edene kadar açık kalır: yanlış PIN ve yanıt gelmemesi
/// burada, girilen alanın hemen altında gösterilir.
class ConnectSheet extends StatefulWidget {
  const ConnectSheet({
    super.key,
    required this.discovery,
    required this.connection,
    required this.settings,
  });

  final DiscoveryService discovery;
  final ConnectionService connection;
  final SettingsService settings;

  static Future<void> show(BuildContext context,
      {required DiscoveryService discovery,
      required ConnectionService connection,
      required SettingsService settings}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      builder: (_) => ConnectSheet(discovery: discovery, connection: connection, settings: settings),
    );
  }

  @override
  State<ConnectSheet> createState() => _ConnectSheetState();
}

class _ConnectSheetState extends State<ConnectSheet> {
  static const _hintDelay = Duration(seconds: 6);

  late final _host = TextEditingController(text: widget.settings.lastHost ?? '');
  final _pin = TextEditingController();
  final _pinFocus = FocusNode();
  String? _macName;
  String? _error;
  bool _busy = false;

  /// Yanıt zaman aşımına uğrayan deneme; Mac sonradan yanıt verirse kaydedilir.
  ({String host, String? name, String pin})? _pending;

  /// Elle IP alanı yalnızca kullanıcı isterse görünür; normalde Bonjour yeterli.
  bool _manual = false;
  Timer? _hintTimer;

  @override
  void initState() {
    super.initState();
    widget.discovery.addListener(_autoSelect);
    widget.connection.addListener(_onStatus);
    widget.discovery.restart();
    // Bir süre sonuç gelmezse izin ipucunu göstermek için yeniden çiz.
    _hintTimer = Timer(_hintDelay, () => mounted ? setState(() {}) : null);
    if (widget.connection.status == LinkStatus.wrongPin) {
      _error = 'Mac PIN\'i reddetti. Menü çubuğundaki güncel PIN\'i girin.';
    }
    _autoSelect();
  }

  @override
  void dispose() {
    widget.discovery.removeListener(_autoSelect);
    widget.connection.removeListener(_onStatus);
    _hintTimer?.cancel();
    _host.dispose();
    _pin.dispose();
    _pinFocus.dispose();
    super.dispose();
  }

  /// Kullanıcı elle seçim yapmadıysa: kayıtlı Mac'i, yoksa tek bulunan Mac'i seç.
  void _autoSelect() {
    if (_manual || !mounted) return;
    final macs = widget.discovery.macs;
    final mac = macs.where((m) => m.name == widget.settings.lastMacName).firstOrNull ??
        (macs.length == 1 ? macs.single : null);
    if (mac == null || _macName == mac.name) return;
    setState(() {
      _host.text = mac.host;
      _macName = mac.name;
    });
  }

  /// Zaman aşımından sonra gelen geç kabul de sayfayı kapatır.
  void _onStatus() {
    final pending = _pending;
    if (pending != null && widget.connection.status == LinkStatus.connected && mounted) {
      _save(pending);
      Navigator.of(context).pop();
    }
  }

  void _save(({String host, String? name, String pin}) c) {
    _pending = null;
    widget.settings.saveLastConnection(host: c.host, macName: c.name, pin: c.pin);
  }

  Future<void> _connect() async {
    final host = _host.text.trim();
    final pin = _pin.text.trim();
    if (host.isEmpty) {
      setState(() => _error = _manual ? 'Mac\'in IP adresini girin.' : 'Listeden bir Mac seçin.');
      return;
    }
    if (pin.length != 4) {
      setState(() => _error = 'PIN 4 haneli olmalı.');
      _pinFocus.requestFocus();
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final attempt = (host: host, name: _macName, pin: pin);
    try {
      await widget.connection.connect(host,
          pin: pin, name: _macName, deviceName: widget.settings.deviceName);
      final result = await widget.connection.waitForPairing();
      if (!mounted) return;
      switch (result) {
        case LinkStatus.connected:
          HapticFeedback.lightImpact();
          _save(attempt);
          Navigator.of(context).pop();
        case LinkStatus.wrongPin:
          HapticFeedback.heavyImpact();
          _pin.clear();
          _pinFocus.requestFocus();
          setState(() => _error =
              'PIN yanlış. Mac menü çubuğundaki PIN\'i kontrol edin (5 hatalı denemede 1 dk beklemeniz gerekir).');
        default:
          _pending = attempt;
          setState(() => _error =
              'Mac yanıt vermedi. Mac uygulaması açık mı, iki cihaz aynı Wi‑Fi\'de mi? Arka planda denemeye devam ediliyor.');
      }
    } on Object {
      if (mounted) {
        setState(() => _error = '"$host" adresine ulaşılamadı. Adresi kontrol edin.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.viewInsetsOf(context).bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Mac\'e bağlan',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Text(
              'PIN, Mac menü çubuğundaki PadLink simgesine tıklayınca görünür.',
              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 20),
            _macList(context),
            const SizedBox(height: 4),
            _manual ? _manualField() : _manualToggle(),
            const SizedBox(height: 16),
            _pinField(context),
            AnimatedSize(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              child: _error == null
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Icon(Icons.error_outline_rounded, size: 18, color: scheme.error),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(_error!,
                              style: theme.textTheme.bodyMedium?.copyWith(color: scheme.error)),
                        ),
                      ]),
                    ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _busy ? null : _connect,
              child: _busy
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: scheme.onSurface),
                      ),
                      const SizedBox(width: 12),
                      const Text('Bağlanıyor…'),
                    ])
                  : const Text('Bağlan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _macList(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListenableBuilder(
      listenable: widget.discovery,
      builder: (context, _) {
        final macs = widget.discovery.macs;
        if (macs.isEmpty) {
          final waitedLong = DateTime.now().difference(widget.discovery.startedAt) >= _hintDelay;
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: waitedLong
                    ? Icon(Icons.wifi_find_rounded, size: 20, color: scheme.onSurfaceVariant)
                    : const SizedBox.square(
                        dimension: 20, child: CircularProgressIndicator(strokeWidth: 2)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(waitedLong ? 'Mac bulunamadı' : 'Yerel ağda aranıyor…',
                      style: theme.textTheme.bodyLarge),
                  const SizedBox(height: 2),
                  Text(
                    waitedLong
                        ? 'iPhone ve Mac aynı Wi‑Fi\'de mi? iPhone Ayarlar → Gizlilik ve Güvenlik → Yerel Ağ → PadLink açık olmalı.'
                        : 'Mac\'te PadLink uygulamasının açık olduğundan emin olun.',
                    style: theme.textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ]),
              ),
            ]),
          );
        }
        return Material(
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(14),
          clipBehavior: Clip.antiAlias,
          child: Column(children: [
            for (final mac in macs)
              ListTile(
                minTileHeight: 60,
                leading: const Icon(Icons.laptop_mac_rounded),
                title: Text(mac.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(mac.host),
                selected: !_manual && _macName == mac.name,
                selectedTileColor: scheme.primary.withValues(alpha: 0.12),
                trailing: !_manual && _macName == mac.name
                    ? Icon(Icons.check_circle_rounded, color: scheme.primary)
                    : null,
                onTap: () {
                  setState(() {
                    _manual = false;
                    _error = null;
                    _host.text = mac.host;
                    _macName = mac.name;
                  });
                  _pinFocus.requestFocus();
                },
              ),
          ]),
        );
      },
    );
  }

  Widget _manualToggle() => Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () => setState(() {
            _manual = true;
            _macName = null;
            _error = null;
          }),
          child: const Text('Listede yok mu? IP ile bağlan'),
        ),
      );

  Widget _manualField() => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          controller: _host,
          // iOS'ta "numbersAndPunctuation" klavyesi: Türkçe bölgede de nokta içerir.
          keyboardType: const TextInputType.numberWithOptions(signed: true, decimal: true),
          autocorrect: false,
          autofocus: true,
          textInputAction: TextInputAction.next,
          inputFormatters: [
            // Ondalık ayırıcı virgül olan klavyelerde virgülü noktaya çevir.
            TextInputFormatter.withFunction(
                (_, value) => value.copyWith(text: value.text.replaceAll(',', '.'))),
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          decoration: const InputDecoration(
            labelText: 'Mac IP adresi',
            hintText: '192.168.1.20',
            helperText: 'Mac Terminal\'de: ipconfig getifaddr en0',
          ),
          onChanged: (_) => _macName = null,
          onSubmitted: (_) => _pinFocus.requestFocus(),
        ),
      );

  Widget _pinField(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: 'PIN',
      child: TextField(
        controller: _pin,
        focusNode: _pinFocus,
        keyboardType: TextInputType.number,
        maxLength: 4,
        autofocus: !_manual,
        textAlign: TextAlign.center,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: theme.textTheme.headlineMedium?.copyWith(
          letterSpacing: 18,
          fontWeight: FontWeight.w600,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        decoration: InputDecoration(
          hintText: '––––',
          hintStyle: theme.textTheme.headlineMedium?.copyWith(
            letterSpacing: 18,
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.45),
          ),
          counterText: '',
          // Harf aralığı son karakterden sonra da eklenir; soldan aynı kadar
          // boşluk vererek rakamları optik olarak ortala.
          contentPadding: const EdgeInsets.fromLTRB(18, 16, 0, 16),
        ),
        onChanged: (value) {
          if (_error != null) setState(() => _error = null);
          // 4. hane girilince doğrudan bağlan.
          if (value.length == 4 && _host.text.isNotEmpty && !_busy) _connect();
        },
        onSubmitted: (_) => _connect(),
      ),
    );
  }
}
