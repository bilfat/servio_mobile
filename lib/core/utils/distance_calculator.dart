import 'dart:math' as math;

/// Geographic distance computation and display helpers (Haversine).
class DistanceCalculator {
  const DistanceCalculator._();

  static const double _earthRadiusKm = 6371.0;

  /// Computes great-circle distance in kilometers between two coordinates.
  static double calculateKm(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    if (lat1 == lat2 && lng1 == lng2) {
      return 0.0;
    }

    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);
    final radLat1 = _toRadians(lat1);
    final radLat2 = _toRadians(lat2);

    final sinHalfLat = math.sin(dLat / 2);
    final sinHalfLng = math.sin(dLng / 2);

    final a =
        sinHalfLat * sinHalfLat +
        math.cos(radLat1) * math.cos(radLat2) * sinHalfLng * sinHalfLng;
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return _earthRadiusKm * c;
  }

  /// Formats [km] into compact Indonesian UI units (`450 m`, `2.4 km`, `15 km`).
  static String formatDistance(double km) {
    if (km.isNaN || km.isInfinite || km <= 0) {
      return '0 m';
    }
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    if (km < 10.0) {
      return '${km.toStringAsFixed(1)} km';
    }
    return '${km.round()} km';
  }

  static double _toRadians(double degrees) => degrees * math.pi / 180.0;
}
