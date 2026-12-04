import 'dart:math' as math;

/// Ponto geográfico (graus). Validado na borda (contrato `MapPoint`).
class GeoPoint {
  const GeoPoint(this.lat, this.lng);
  final double lat;
  final double lng;

  Map<String, Object?> toJson() => {'lat': _round(lat), 'lng': _round(lng)};

  static double _round(double v) => (v * 1e6).roundToDouble() / 1e6;

  @override
  bool operator ==(Object other) => other is GeoPoint && other.lat == lat && other.lng == lng;

  @override
  int get hashCode => Object.hash(lat, lng);

  @override
  String toString() => 'GeoPoint($lat, $lng)';
}

/// Contas puras sobre pontos e trajetos (008 tasks T006). Distâncias em metros.
abstract final class RouteMath {
  static const _earth = 6371000.0;

  /// Distância em linha reta (haversine).
  static double distance(GeoPoint a, GeoPoint b) {
    final dLat = _rad(b.lat - a.lat);
    final dLng = _rad(b.lng - a.lng);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(a.lat)) * math.cos(_rad(b.lat)) * math.pow(math.sin(dLng / 2), 2);
    return 2 * _earth * math.asin(math.min(1, math.sqrt(h)));
  }

  /// Comprimento da linha.
  static double length(List<GeoPoint> line) {
    var total = 0.0;
    for (var i = 1; i < line.length; i++) {
      total += distance(line[i - 1], line[i]);
    }
    return total;
  }

  /// Ponto a [fraction] (0 a 1) do comprimento, sobre a própria linha.
  static GeoPoint pointAt(List<GeoPoint> line, double fraction) {
    if (line.isEmpty) throw ArgumentError('linha vazia');
    if (line.length == 1 || fraction <= 0) return line.first;
    if (fraction >= 1) return line.last;
    final target = length(line) * fraction;
    var walked = 0.0;
    for (var i = 1; i < line.length; i++) {
      final step = distance(line[i - 1], line[i]);
      if (walked + step >= target && step > 0) {
        final t = (target - walked) / step;
        final a = line[i - 1];
        final b = line[i];
        return GeoPoint(a.lat + (b.lat - a.lat) * t, a.lng + (b.lng - a.lng) * t);
      }
      walked += step;
    }
    return line.last;
  }

  /// Menor distância de [p] até a linha (projeção plana local, boa para poucos km).
  static double distanceToLine(GeoPoint p, List<GeoPoint> line) {
    if (line.length == 1) return distance(p, line.first);
    var best = double.infinity;
    final k = math.cos(_rad(p.lat));
    for (var i = 1; i < line.length; i++) {
      final a = line[i - 1];
      final b = line[i];
      final ax = (a.lng - p.lng) * k, ay = a.lat - p.lat;
      final bx = (b.lng - p.lng) * k, by = b.lat - p.lat;
      final dx = bx - ax, dy = by - ay;
      final len2 = dx * dx + dy * dy;
      var t = len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2;
      t = t.clamp(0.0, 1.0);
      final cx = ax + dx * t, cy = ay + dy * t;
      final d = math.sqrt(cx * cx + cy * cy) * (math.pi / 180) * _earth;
      if (d < best) best = d;
    }
    return best;
  }

  static double _rad(double deg) => deg * math.pi / 180;
}
