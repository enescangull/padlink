import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../gestures/trackpad_gestures.dart';
import '../l10n/app_localizations.dart';
import '../services/connection_service.dart';
import 'pad_orientation_labels.dart';

/// Dokunmatik yüzey: ham pointer olaylarını [TrackpadGestures]'a aktarır ve
/// parmakların altında hafif bir iz çizer (gözünüz Mac ekranındayken bile
/// yüzeyin dokunuşu aldığını gösterir).
///
/// Parmak izleri ve sürükleme vurgusu kendi [ValueNotifier]'larıyla yeniden
/// çizilir; her pointer olayında widget ağacı yeniden kurulmaz.
class TrackpadSurface extends StatefulWidget {
  const TrackpadSurface({
    super.key,
    required this.gestures,
    required this.connection,
    required this.dragging,
    required this.orientation,
    required this.onConnect,
  });

  final TrackpadGestures gestures;
  final ConnectionService connection;

  /// true iken sürükle-bırak modundayız (Mac'te sol tuş basılı).
  final ValueListenable<bool> dragging;

  /// Yatay tutuşta yüzeyde "yukarı" kenarı gösteren ok çizilir.
  final PadOrientation orientation;
  final VoidCallback onConnect;

  @override
  State<TrackpadSurface> createState() => _TrackpadSurfaceState();
}

class _TrackpadSurfaceState extends State<TrackpadSurface> {
  final _touches = ValueNotifier<Map<int, Offset>>(const {});

  /// İlk hareketten sonra hareket ipucu gizlenir.
  bool _used = false;

  @override
  void dispose() {
    _touches.dispose();
    super.dispose();
  }

  void _setTouch(int pointer, Offset? position) {
    final next = Map.of(_touches.value);
    position == null ? next.remove(pointer) : next[pointer] = position;
    _touches.value = next;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final g = widget.gestures;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        g.pointerDown(e.pointer, e.localPosition, e.timeStamp);
        _setTouch(e.pointer, e.localPosition);
      },
      onPointerMove: (e) {
        g.pointerMove(e.pointer, e.localPosition, e.timeStamp);
        _setTouch(e.pointer, e.localPosition);
        if (!_used && widget.connection.status == LinkStatus.connected) {
          setState(() => _used = true);
        }
      },
      onPointerUp: (e) {
        g.pointerUp(e.pointer, e.timeStamp);
        _setTouch(e.pointer, null);
      },
      onPointerCancel: (e) {
        g.pointerCancel(e.pointer, e.timeStamp);
        _setTouch(e.pointer, null);
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: widget.dragging,
        builder: (context, dragging, child) => AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: dragging ? scheme.primary : scheme.outlineVariant.withValues(alpha: 0.35),
              width: dragging ? 2 : 1,
            ),
          ),
          child: child,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(
              child: CustomPaint(
                painter: _TouchPainter(_touches, widget.dragging, scheme.primary),
              ),
            ),
            _upMarker(scheme),
            ListenableBuilder(
              listenable: widget.connection,
              builder: (context, _) => _overlay(context),
            ),
          ]),
        ),
      ),
    );
  }

  /// Mac ekranının üstüne denk gelen kenarda soluk bir ok. Dikeyde yön belli
  /// olduğundan gizlenir; yön değişince yeni kenara kayarak döner.
  Widget _upMarker(ColorScheme scheme) {
    const duration = Duration(milliseconds: 300);
    final o = widget.orientation;
    return IgnorePointer(
      child: AnimatedOpacity(
        opacity: o == PadOrientation.portrait ? 0 : 1,
        duration: duration,
        child: AnimatedAlign(
          alignment: padUpEdge(o),
          duration: duration,
          curve: Curves.easeOutCubic,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: AnimatedRotation(
              turns: padUpTurns(o),
              duration: duration,
              curve: Curves.easeOutCubic,
              child: Icon(Icons.keyboard_arrow_up_rounded,
                  size: 28, color: scheme.onSurfaceVariant.withValues(alpha: 0.5)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _overlay(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final l = AppLocalizations.of(context);

    final message = switch (widget.connection.status) {
      LinkStatus.connected => null,
      LinkStatus.connecting => (l.connecting, l.waitingForMac),
      LinkStatus.lost => (l.connectionLost, l.connectionLostHint),
      LinkStatus.wrongPin => (l.wrongPin, l.wrongPinHint),
      LinkStatus.searching => (l.connectToMac, l.connectToMacHint),
    };

    if (message == null) {
      return IgnorePointer(
        child: AnimatedOpacity(
          opacity: _used ? 0 : 1,
          duration: const Duration(milliseconds: 400),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                l.usageHint,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
      );
    }

    final (title, body) = message;
    final actionable = widget.connection.status != LinkStatus.connecting;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.laptop_mac_rounded, size: 40, color: scheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Text(
              body,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant, height: 1.4),
            ),
          ),
          if (actionable) ...[
            const SizedBox(height: 20),
            FilledButton.tonal(
              onPressed: widget.onConnect,
              style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
              child: Text(switch (widget.connection.status) {
                LinkStatus.searching => l.pickMac,
                LinkStatus.wrongPin => l.enterPin,
                _ => l.connectionSettings,
              }),
            ),
          ],
        ]),
      ),
    );
  }
}

class _TouchPainter extends CustomPainter {
  _TouchPainter(this.touches, this.dragging, this.color)
      : super(repaint: Listenable.merge([touches, dragging]));

  final ValueListenable<Map<int, Offset>> touches;
  final ValueListenable<bool> dragging;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final strong = dragging.value;
    final fill = Paint()..color = color.withValues(alpha: strong ? 0.28 : 0.14);
    final ring = Paint()
      ..color = color.withValues(alpha: strong ? 0.7 : 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final p in touches.value.values) {
      canvas.drawCircle(p, 30, fill);
      canvas.drawCircle(p, 30, ring);
    }
  }

  @override
  bool shouldRepaint(_TouchPainter old) => old.color != color;
}
