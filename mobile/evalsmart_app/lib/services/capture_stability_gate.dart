import 'dart:math' as math;

/// A ready frame alone is not enough. Same paper + stable geometry + elapsed
/// time are required. This class never saves results or reads answer letters.
class CaptureStabilityGate {
  String? _key;
  List<List<double>>? _corners;
  DateTime? _firstReady;
  int _streak = 0;

  void reset() {
    _key = null;
    _corners = null;
    _firstReady = null;
    _streak = 0;
  }

  bool observe(Map<String, dynamic> data, DateTime now) {
    final raw = data['corners'];
    if (data['ready'] != true || raw is! List || raw.length != 4) {
      reset();
      return false;
    }
    final points = <List<double>>[];
    for (final row in raw) {
      if (row is! List || row.length != 2 || row.any((v) => v is! num)) {
        reset();
        return false;
      }
      final point = row.map((v) => (v as num).toDouble()).toList();
      if (point.any((v) => !v.isFinite || v < 0 || v > 1)) {
        reset();
        return false;
      }
      points.add(point);
    }
    final key = data['capture_key']?.toString();
    if (key == null || key.isEmpty) {
      reset();
      return false;
    }
    final previous = _corners;
    var displacement = 1.0;
    if (previous != null) {
      displacement = 0;
      for (var i = 0; i < 4; i++) {
        final dx = points[i][0] - previous[i][0];
        final dy = points[i][1] - previous[i][1];
        displacement = math.max(displacement, math.sqrt(dx * dx + dy * dy));
      }
    }
    if (_key != key || displacement > 0.015) {
      _firstReady = now;
      _streak = 0;
    }
    _key = key;
    _corners = points;
    _streak++;
    return _streak >= 2 && now.difference(_firstReady!).inMilliseconds >= 900;
  }
}
