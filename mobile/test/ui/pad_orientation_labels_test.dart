import 'package:flutter_test/flutter_test.dart';
import 'package:padlink/gestures/trackpad_gestures.dart';
import 'package:padlink/ui/pad_orientation_labels.dart';

void main() {
  test('yukarı oku, imleci yukarı götüren kenarı gösterir', () {
    for (final o in PadOrientation.values) {
      final edge = padUpEdge(o);
      // Parmağı okun gösterdiği kenara doğru kaydırmak Mac'te imleci yukarı (y < 0) götürmeli.
      final (x, y) = o.rotate(edge.x, edge.y);
      expect(y, lessThan(0), reason: '$o');
      expect(x, 0, reason: '$o');
    }
  });
}
