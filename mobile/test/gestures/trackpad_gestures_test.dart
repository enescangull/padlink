import 'package:flutter_test/flutter_test.dart';
import 'package:padlink/gestures/trackpad_gestures.dart';

void main() {
  late List<String> log;
  late TrackpadGestures g;

  Duration ms(int v) => Duration(milliseconds: v);

  setUp(() {
    log = [];
    g = TrackpadGestures(
      onMove: (dx, dy) => log.add('move'),
      onScroll: (dx, dy) => log.add('scroll ${dx.sign.toInt()},${dy.sign.toInt()}'),
      onClick: (b) => log.add('click ${b.name}'),
      onDragStart: () => log.add('dragStart'),
      onDragEnd: () => log.add('dragEnd'),
      onSwipe: (d) => log.add('swipe ${d.name}'),
    )..sensitivity = 1;
  });

  test('tek parmak dokunma → sol tık', () {
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerUp(1, ms(100));
    expect(log, ['click left']);
  });

  test('iki parmak dokunma → sağ tık', () {
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerDown(2, const Offset(150, 100), ms(10));
    g.pointerUp(1, ms(100));
    g.pointerUp(2, ms(110));
    expect(log, ['click right']);
  });

  test('tek parmak kaydırma → hareket, tık yok', () {
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerMove(1, const Offset(130, 100), ms(16));
    g.pointerUp(1, ms(32));
    expect(log, ['move']);
  });

  test('iki parmak kaydırma → scroll (doğal yön)', () {
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerDown(2, const Offset(150, 100), ms(0));
    g.pointerMove(1, const Offset(100, 140), ms(16));
    g.pointerUp(1, ms(300));
    g.pointerUp(2, ms(300));
    expect(log, ['scroll 0,1']);
  });

  test('doğal kaydırma kapalıyken yön ters', () {
    g.naturalScroll = false;
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerDown(2, const Offset(150, 100), ms(0));
    g.pointerMove(1, const Offset(100, 140), ms(16));
    expect(log, ['scroll 0,-1']);
  });

  test('dokun + tekrar dokunup kaydır → sürükle-bırak', () {
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerUp(1, ms(80));
    g.pointerDown(2, const Offset(105, 100), ms(200));
    g.pointerMove(2, const Offset(140, 100), ms(216));
    g.pointerMove(2, const Offset(170, 100), ms(232));
    g.pointerUp(2, ms(400));
    expect(log, ['click left', 'dragStart', 'move', 'move', 'dragEnd']);
  });

  test('pencere dışında ikinci dokunuş sürükleme başlatmaz', () {
    g.pointerDown(1, const Offset(100, 100), ms(0));
    g.pointerUp(1, ms(80));
    g.pointerDown(2, const Offset(100, 100), ms(1000));
    g.pointerMove(2, const Offset(140, 100), ms(1016));
    g.pointerUp(2, ms(1100));
    expect(log, ['click left', 'move']);
  });

  test('hızlı hareket ivmelenir', () {
    final deltas = <double>[];
    final a = TrackpadGestures(
      onMove: (dx, _) => deltas.add(dx),
      onScroll: (_, _) {},
      onClick: (_) {},
      onDragStart: () {},
      onDragEnd: () {},
    )..sensitivity = 1;
    a.pointerDown(1, Offset.zero, ms(0));
    a.pointerMove(1, const Offset(2, 0), ms(16)); // yavaş
    a.pointerMove(1, const Offset(42, 0), ms(32)); // hızlı
    expect(deltas[0], closeTo(2, 0.001));
    expect(deltas[1], greaterThan(40 * 1.5));
  });

  test('yatay tutuşta hareket kullanıcıya göre döner', () {
    final moves = <(double, double)>[];
    final r = TrackpadGestures(
      onMove: (dx, dy) => moves.add((dx, dy)),
      onScroll: (_, _) {},
      onClick: (_) {},
      onDragStart: () {},
      onDragEnd: () {},
    )..sensitivity = 1;
    // Şarj girişi sağda: kullanıcının "sağa" kaydırması ekranda aşağı (+y) yönüdür.
    r.orientation = PadOrientation.landscapePortRight;
    r.pointerDown(1, Offset.zero, ms(0));
    r.pointerMove(1, const Offset(0, 2), ms(16));
    expect(moves.last.$1, closeTo(2, 0.001));
    expect(moves.last.$2, closeTo(0, 0.001));
    r.pointerUp(1, ms(20));
    // Şarj girişi solda: kullanıcının "sağa" kaydırması ekranda yukarı (-y) yönüdür.
    r.orientation = PadOrientation.landscapePortLeft;
    r.pointerDown(2, Offset.zero, ms(1000));
    r.pointerMove(2, const Offset(0, -2), ms(1016));
    expect(moves.last.$1, closeTo(2, 0.001));
    expect(moves.last.$2, closeTo(0, 0.001));
  });

  test('üç parmak kaydırma → tek swipe, tık yok', () {
    for (final p in [1, 2, 3]) {
      g.pointerDown(p, Offset(100.0 * p, 300), ms(0));
    }
    // Üç parmak birlikte 80 px yukarı, 4 adımda.
    for (var step = 1; step <= 4; step++) {
      for (final p in [1, 2, 3]) {
        g.pointerMove(p, Offset(100.0 * p, 300 - 20.0 * step), ms(16 * step));
      }
    }
    for (final p in [1, 2, 3]) {
      g.pointerUp(p, ms(100));
    }
    expect(log, ['swipe up']);
  });

  test('üç parmak yatay tutuşta döner', () {
    g.orientation = PadOrientation.landscapePortRight;
    for (final p in [1, 2, 3]) {
      g.pointerDown(p, Offset(100.0 * p, 300), ms(0));
    }
    for (final p in [1, 2, 3]) {
      g.pointerMove(p, Offset(100.0 * p, 380), ms(16)); // ekranda aşağı = kullanıcıya sağ
    }
    expect(log, ['swipe right']);
  });
}
