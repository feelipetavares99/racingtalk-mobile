import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// The part of the lap on screen and the point under the finger, shared by all
/// charts and the map. Everything is a lap fraction, 0..1.
class LapViewController extends ChangeNotifier {
  static const double _smallestView = 0.02;

  double _start = 0;
  double _end = 1;
  int? _zone;

  double get start => _start;
  double get end => _end;

  /// Index of the zone picked by the user, null for the whole lap or after a
  /// manual zoom.
  int? get zone => _zone;

  /// On its own, so moving the finger does not redraw the curves.
  final ValueNotifier<double?> cursor = ValueNotifier<double?>(null);

  void showAll() => _show(0, 1, null);

  /// Shows a zone with a little of the track on each side.
  void showZone(int index, double start, double end) {
    final double margin = (end - start) * 0.15;
    _show(start - margin, end + margin, index);
  }

  /// Zooms by [factor] around the fingers. [anchor] is where they are now and
  /// [shift] how far they moved, both as fractions of the visible part.
  void zoom({
    required double factor,
    required double anchor,
    double shift = 0,
  }) {
    final double width = _end - _start;
    final double newWidth = (width / factor).clamp(_smallestView, 1.0);
    final double fixed = _start + width * (anchor - shift);
    final double start = (fixed - newWidth * anchor).clamp(0.0, 1.0 - newWidth);
    _show(start, start + newWidth, null);
  }

  void pointAt(double fractionOfView) =>
      cursor.value = _start + (_end - _start) * fractionOfView.clamp(0.0, 1.0);

  void _show(double start, double end, int? zone) {
    _start = math.max(0, start);
    _end = math.min(1, end);
    _zone = zone;
    final double? point = cursor.value;
    if (point != null && (point < _start || point > _end)) {
      cursor.value = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    cursor.dispose();
    super.dispose();
  }
}
