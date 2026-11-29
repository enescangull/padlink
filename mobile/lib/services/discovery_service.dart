import 'dart:async';
import 'dart:io';

import 'package:bonsoir/bonsoir.dart';
import 'package:flutter/foundation.dart';

class DiscoveredMac {
  const DiscoveredMac({required this.name, required this.host, required this.port});
  final String name;

  /// Tercihen IPv4 adresi; yoksa mDNS hostname (bağlanırken çözülür).
  final String host;
  final int port;
}

/// `_padlink._udp` Bonjour servislerini yerel ağda arar.
class DiscoveryService extends ChangeNotifier {
  static const serviceType = '_padlink._udp';

  BonsoirDiscovery? _discovery;
  StreamSubscription<BonsoirDiscoveryEvent>? _subscription;
  final Map<String, DiscoveredMac> _macs = {};

  List<DiscoveredMac> get macs => List.unmodifiable(_macs.values);

  /// Son aramanın başlangıcı; UI uzun süre sonuç yoksa izin ipucu göstermek için kullanır.
  DateTime startedAt = DateTime.now();

  /// Aramayı sıfırdan başlatır. iOS'ta Yerel Ağ izni ilk aramadan *sonra* verilirse
  /// mevcut tarayıcı sonuç üretmeyebilir; bağlantı sayfası açılırken ve uygulamaya
  /// dönülürken çağrılır.
  Future<void> restart() async {
    await stop();
    await start();
  }

  Future<void> start() async {
    if (_discovery != null) return;
    startedAt = DateTime.now();
    final discovery = BonsoirDiscovery(type: serviceType);
    _discovery = discovery;
    await discovery.initialize();
    _subscription = discovery.eventStream!.listen((event) {
      switch (event) {
        case BonsoirDiscoveryServiceFoundEvent(:final service):
          discovery.serviceResolver.resolveService(service);
        case BonsoirDiscoveryServiceResolvedEvent(:final service) ||
              BonsoirDiscoveryServiceUpdatedEvent(:final service):
          _add(service);
        case BonsoirDiscoveryServiceLostEvent(:final service):
          if (_macs.remove(service.name) != null) notifyListeners();
        default:
          break;
      }
    });
    await discovery.start();
  }

  void _add(BonsoirService service) {
    final ipv4 = service.hostAddresses
        .where((a) => InternetAddress.tryParse(a)?.type == InternetAddressType.IPv4)
        .firstOrNull;
    final host = ipv4 ?? service.hostname ?? service.hostAddress;
    if (host == null) return;
    _macs[service.name] = DiscoveredMac(name: service.name, host: host, port: service.port);
    notifyListeners();
  }

  Future<void> stop() async {
    await _subscription?.cancel();
    await _discovery?.stop();
    _subscription = null;
    _discovery = null;
  }

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
