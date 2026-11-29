import 'dart:math' as math;
import 'dart:ui' show Offset;

enum MouseButton { left, right }

/// Üç parmakla kaydırmanın yönü (kullanıcının bakış açısına göre).
enum SwipeDirection { up, down, left, right }

/// Telefonun elde tutuluş yönü. Ekran her zaman dikey çizilir; yan tutulduğunda
/// hareket ve kaydırma vektörleri kullanıcının bakış açısına döndürülür.
enum PadOrientation {
  portrait,

  /// Telefon saat yönünün tersine çevrilmiş: şarj girişi sağda.
  landscapePortRight,

  /// Telefon saat yönünde çevrilmiş: şarj girişi solda.
  landscapePortLeft;

  /// Ekran koordinatındaki (dx, dy)'yi kullanıcının gördüğü yöne çevirir.
  (double, double) rotate(double dx, double dy) => switch (this) {
        portrait => (dx, dy),
        landscapePortRight => (dy, -dx),
        landscapePortLeft => (-dy, dx),
      };
}

/// Ham pointer olaylarından trackpad hareketlerini çıkaran saf Dart durum makinesi.
/// Flutter'a bağımlı değildir; `Listener` olaylarını UI katmanı buraya aktarır.
///
/// - 1 parmak kaydırma → [onMove] (pointer acceleration uygulanmış)
/// - 1 parmak dokunma → sol tık
/// - 2 parmak dokunma → sağ tık
/// - 2 parmak kaydırma → [onScroll]
/// - Dokun + hemen tekrar dokunup kaydır → [onDragStart] / hareket / [onDragEnd]
/// - 3 parmak kaydırma → [onSwipe] (hareket başına bir kez)
class TrackpadGestures {
  TrackpadGestures({
    required this.onMove,
    required this.onScroll,
    required this.onClick,
    required this.onDragStart,
    required this.onDragEnd,
    this.onSwipe,
  });

  final void Function(double dx, double dy) onMove;
  final void Function(double dx, double dy) onScroll;
  final void Function(MouseButton button) onClick;
  final void Function() onDragStart;
  final void Function() onDragEnd;
  final void Function(SwipeDirection direction)? onSwipe;

  /// Üç parmak kaydırmasının tetiklenmesi için ağırlık merkezinin alması gereken yol.
  static const swipeDistance = 50.0;

  /// İmleç hız çarpanı (yavaş hareketteki taban kazanç).
  double sensitivity = 1.5;
  double scrollSpeed = 1.0;

  /// true: içerik parmağı takip eder (macOS varsayılanı).
  bool naturalScroll = true;

  PadOrientation orientation = PadOrientation.portrait;

  static const tapMaxDuration = Duration(milliseconds: 250);
  static const doubleTapWindow = Duration(milliseconds: 300);

  /// Bu kadar (mantıksal px) yol alan dokunuş artık "tap" sayılmaz.
  static const tapSlop = 10.0;
  static const _doubleTapRadius = 60.0;

  // Acceleration: hız (px/ms) eşiği aşınca kazanç doğrusal artar, sonra doyar.
  static const _accelThreshold = 0.25;
  static const _accelFactor = 0.8;
  static const _accelMaxSpeed = 2.25;

  final Map<int, Offset> _pointers = {};
  int _maxPointers = 0;
  Duration _gestureStart = Duration.zero;
  Duration _lastMoveTime = Duration.zero;
  Offset _gestureOrigin = Offset.zero;
  double _travel = 0;
  Offset _swipe = Offset.zero;
  bool _swiped = false;
  bool _dragCandidate = false;
  bool _dragging = false;
  Duration? _lastTapEnd;
  Offset _lastTapPosition = Offset.zero;

  bool get isDragging => _dragging;

  void pointerDown(int pointer, Offset position, Duration time) {
    if (_pointers.isEmpty) {
      _maxPointers = 0;
      _travel = 0;
      _swipe = Offset.zero;
      _swiped = false;
      _gestureStart = time;
      _lastMoveTime = time;
      _gestureOrigin = position;
      final lastTap = _lastTapEnd;
      _dragCandidate = lastTap != null &&
          time - lastTap < doubleTapWindow &&
          (position - _lastTapPosition).distance < _doubleTapRadius;
    }
    _pointers[pointer] = position;
    _maxPointers = math.max(_maxPointers, _pointers.length);
  }

  void pointerMove(int pointer, Offset position, Duration time) {
    final previous = _pointers[pointer];
    if (previous == null) return;
    _pointers[pointer] = position;
    final delta = position - previous;
    _travel += delta.distance;

    // Gesture boyunca hep tek parmak varsa imleç; 2 parmaktan 1'e inince
    // imleç sıçramasın diye hiçbir şey yapılmaz.
    if (_maxPointers == 1) {
      if (_dragCandidate && !_dragging && _travel > tapSlop) {
        _dragging = true;
        onDragStart();
      }
      final gain = _gain(delta.distance, time - _lastMoveTime);
      _lastMoveTime = time;
      final (x, y) = orientation.rotate(delta.dx * gain, delta.dy * gain);
      onMove(x, y);
    } else if (_maxPointers == 3) {
      _trackSwipe(delta);
    } else if (_maxPointers == 2 && _pointers.length == 2) {
      // Ağırlık merkezinin hareketi = hareket eden parmağın delta'sı / 2.
      final factor = scrollSpeed * (naturalScroll ? 1 : -1) / 2;
      final (x, y) = orientation.rotate(delta.dx * factor, delta.dy * factor);
      onScroll(x, y);
    }
  }

  void pointerUp(int pointer, Duration time) => _end(pointer, time, cancelled: false);

  void pointerCancel(int pointer, Duration time) => _end(pointer, time, cancelled: true);

  void _end(int pointer, Duration time, {required bool cancelled}) {
    if (_pointers.remove(pointer) == null || _pointers.isNotEmpty) return;

    final isTap = !cancelled &&
        time - _gestureStart < tapMaxDuration &&
        _travel < tapSlop * _maxPointers;

    _lastTapEnd = null;
    if (_dragging) {
      _dragging = false;
      onDragEnd();
    } else if (isTap && _maxPointers == 1) {
      onClick(MouseButton.left);
      _lastTapEnd = time;
      _lastTapPosition = _gestureOrigin;
    } else if (isTap && _maxPointers == 2) {
      onClick(MouseButton.right);
    }
    _dragCandidate = false;
  }

  /// Ağırlık merkezi (= parmak delta'larının ortalaması) eşiği aşınca baskın
  /// eksende bir kez tetikler; parmaklar kalkana kadar yeni tetikleme olmaz.
  void _trackSwipe(Offset delta) {
    if (_swiped) return;
    _swipe += delta / 3;
    if (_swipe.distance < swipeDistance) return;
    _swiped = true;
    final (x, y) = orientation.rotate(_swipe.dx, _swipe.dy);
    onSwipe?.call(x.abs() > y.abs()
        ? (x > 0 ? SwipeDirection.right : SwipeDirection.left)
        : (y > 0 ? SwipeDirection.down : SwipeDirection.up));
  }

  double _gain(double distance, Duration elapsed) {
    final ms = elapsed.inMicroseconds > 0 ? elapsed.inMicroseconds / 1000 : 8.0;
    final speed = distance / ms;
    final boost = (speed - _accelThreshold).clamp(0.0, _accelMaxSpeed) * _accelFactor;
    return sensitivity * (1 + boost);
  }
}
