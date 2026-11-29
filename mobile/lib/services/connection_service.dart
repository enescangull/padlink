import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

enum LinkStatus {
  /// Henüz hedef Mac yok; Bonjour ile aranıyor.
  searching,

  /// Hedef var, PIN'li "hello" gönderildi, yanıt bekleniyor.
  connecting,
  connected,

  /// Bağlıydı, 3 sn boyunca pong gelmedi. Arka planda yeniden deneniyor.
  lost,

  /// Mac PIN'i reddetti; kullanıcı yeni PIN girene kadar deneme yapılmaz
  /// (Mac 5 hatalı denemede IP'yi kilitler).
  wrongPin,
}

/// Mac ile UDP üzerinden konuşur: eşleştirme, 1 sn'lik ping/pong ve olay gönderimi.
///
/// Hareket ve scroll delta'ları biriktirilir ve en fazla [batchWindow] içinde
/// tek paket olarak gönderilir. Ayrık olaylar (tık, tuş...) göndermeden önce
/// bekleyen hareketi boşaltır, böylece sıralama korunur.
class ConnectionService extends ChangeNotifier {
  static const defaultPort = 50505;
  static const batchWindow = Duration(milliseconds: 8);
  static const heartbeat = Duration(seconds: 1);
  static const liveness = Duration(seconds: 3);

  LinkStatus _status = LinkStatus.searching;
  LinkStatus get status => _status;
  String? macName;

  RawDatagramSocket? _socket;
  InternetAddress? _target;
  int _port = defaultPort;
  String _pin = '';
  String _deviceName = 'iPhone';
  bool _paired = false;
  DateTime _lastReply = DateTime.fromMillisecondsSinceEpoch(0);
  Timer? _heartbeatTimer;
  Timer? _flushTimer;
  double _moveX = 0, _moveY = 0;
  double _scrollX = 0, _scrollY = 0;

  bool get hasTarget => _target != null;

  /// [host] bir IP adresi ya da mDNS hostname olabilir.
  Future<void> connect(String host,
      {int port = defaultPort, required String pin, String? name, String deviceName = 'iPhone'}) async {
    final address = InternetAddress.tryParse(host) ??
        (await InternetAddress.lookup(host, type: InternetAddressType.IPv4)).first;
    await _ensureSocket();
    _target = address;
    _port = port;
    _pin = pin;
    _deviceName = deviceName;
    macName = name;
    _paired = false;
    _setStatus(LinkStatus.connecting);
    _sendHello();
    _heartbeatTimer ??= Timer.periodic(heartbeat, (_) => _tick());
  }

  /// [connect] sonrası Mac'in yanıtını bekler: `connected`, `wrongPin` ya da
  /// [timeout] dolarsa o anki durum (genelde `connecting`) döner.
  Future<LinkStatus> waitForPairing({Duration timeout = const Duration(seconds: 4)}) {
    bool settled() => _status == LinkStatus.connected || _status == LinkStatus.wrongPin;
    if (settled()) return Future.value(_status);
    final completer = Completer<LinkStatus>();
    void check() {
      if (settled() && !completer.isCompleted) completer.complete(_status);
    }

    addListener(check);
    return completer.future
        .timeout(timeout, onTimeout: () => _status)
        .whenComplete(() => removeListener(check));
  }

  /// Uygulama arka plandan dönünce soketi yenile (iOS askıya alınca soket ölebilir).
  Future<void> resume() async {
    _socket?.close();
    _socket = null;
    if (_target == null) return;
    await _ensureSocket();
    _paired = false;
    if (_status != LinkStatus.wrongPin) _sendHello();
  }

  // MARK: - Olaylar

  void addMove(double dx, double dy) {
    _moveX += dx;
    _moveY += dy;
    _flushTimer ??= Timer(batchWindow, flush);
  }

  void addScroll(double dx, double dy) {
    _scrollX += dx;
    _scrollY += dy;
    _flushTimer ??= Timer(batchWindow, flush);
  }

  void click(String button) => _sendDiscrete({'t': 'click', 'b': button});
  void buttonDown() => _sendDiscrete({'t': 'down', 'b': 'left'});
  void buttonUp() => _sendDiscrete({'t': 'up', 'b': 'left'});
  /// Üç parmak kaydırma; Mac yönü sistem hareketine çevirir.
  void swipe(String direction) => _sendDiscrete({'t': 'swipe', 'd': direction});
  void text(String s) => _sendDiscrete({'t': 'text', 's': s});

  /// [key]: enter | backspace | tab | esc
  void key(String key) => _sendDiscrete({'t': 'key', 'k': key});

  /// Bekleyen birikmiş hareketi hemen gönder.
  void flush() {
    _flushTimer?.cancel();
    _flushTimer = null;
    if (_moveX != 0 || _moveY != 0) {
      _send({'t': 'move', 'dx': _round(_moveX), 'dy': _round(_moveY)});
      _moveX = _moveY = 0;
    }
    if (_scrollX != 0 || _scrollY != 0) {
      _send({'t': 'scroll', 'dx': _round(_scrollX), 'dy': _round(_scrollY)});
      _scrollX = _scrollY = 0;
    }
  }

  void _sendDiscrete(Map<String, Object> message) {
    flush();
    _send(message);
  }

  // MARK: - Ağ

  Future<void> _ensureSocket() async {
    if (_socket != null) return;
    final socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.listen((event) {
      if (event != RawSocketEvent.read) return;
      final datagram = socket.receive();
      if (datagram == null || datagram.address != _target) return;
      _onReply(datagram.data);
    });
    _socket = socket;
  }

  void _onReply(List<int> data) {
    final Map<String, dynamic> message;
    try {
      message = jsonDecode(utf8.decode(data)) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    switch (message['t']) {
      case 'hello':
        if (message['ok'] == true) {
          _paired = true;
          _lastReply = DateTime.now();
          macName = message['n'] as String? ?? macName;
          _setStatus(LinkStatus.connected);
        } else {
          _paired = false;
          _setStatus(LinkStatus.wrongPin);
        }
      case 'pong':
        _lastReply = DateTime.now();
        if (_paired) _setStatus(LinkStatus.connected);
    }
  }

  void _tick() {
    if (_target == null) return;
    if (_paired && DateTime.now().difference(_lastReply) > liveness) {
      _paired = false;
      _setStatus(LinkStatus.lost);
    }
    if (_paired) {
      _send({'t': 'ping'}, force: true);
    } else if (_status != LinkStatus.wrongPin) {
      _sendHello();
    }
  }

  void _sendHello() => _send({'t': 'hello', 'pin': _pin, 'n': _deviceName}, force: true);

  /// Eşleşmeden önce yalnızca hello/ping gider; olaylar sessizce düşer.
  void _send(Map<String, Object> message, {bool force = false}) {
    final socket = _socket, target = _target;
    if (socket == null || target == null || (!_paired && !force)) return;
    try {
      socket.send(utf8.encode(jsonEncode(message)), target, _port);
    } on SocketException {
      // Ağ geçici olarak yoksa paket düşer; heartbeat durumu "koptu"ya çeker.
    }
  }

  void _setStatus(LinkStatus status) {
    if (_status == status) return;
    _status = status;
    notifyListeners();
  }

  static double _round(double v) => (v * 100).roundToDouble() / 100;

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _flushTimer?.cancel();
    _socket?.close();
    super.dispose();
  }
}
