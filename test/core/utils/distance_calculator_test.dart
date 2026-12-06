import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/utils/distance_calculator.dart';

void main() {
  group('DistanceCalculator', () {
    test('returns 0.0 km for identical coordinates', () {
      final km = DistanceCalculator.calculateKm(
        -6.2442,
        106.7988,
        -6.2442,
        106.7988,
      );
      expect(km, closeTo(0.0, 0.0001));
    });

    test('computes realistic Haversine distances across Indonesia', () {
      // Monas (-6.1754, 106.8272) to Blok M (-6.2442, 106.7988) ~ 8.3 km
      final monasToBlokM = DistanceCalculator.calculateKm(
        -6.1754,
        106.8272,
        -6.2442,
        106.7988,
      );
      expect(monasToBlokM, greaterThan(7.0));
      expect(monasToBlokM, lessThan(10.0));

      // Jakarta (-6.2088, 106.8456) to Bandung (-6.9175, 107.6191) ~ 116 km
      final jktToBdg = DistanceCalculator.calculateKm(
        -6.2088,
        106.8456,
        -6.9175,
        107.6191,
      );
      expect(jktToBdg, greaterThan(105.0));
      expect(jktToBdg, lessThan(130.0));

      // Symmetry check
      final bdgToJkt = DistanceCalculator.calculateKm(
        -6.9175,
        107.6191,
        -6.2088,
        106.8456,
      );
      expect(bdgToJkt, closeTo(jktToBdg, 0.0001));
    });

    test('formatDistance formats meters under 1 km and km above', () {
      expect(DistanceCalculator.formatDistance(-1.0), '0 m');
      expect(DistanceCalculator.formatDistance(0.0), '0 m');
      expect(DistanceCalculator.formatDistance(0.45), '450 m');
      expect(DistanceCalculator.formatDistance(0.999), '999 m');
      expect(DistanceCalculator.formatDistance(1.0), '1.0 km');
      expect(DistanceCalculator.formatDistance(2.44), '2.4 km');
      expect(DistanceCalculator.formatDistance(14.7), '15 km');
      expect(DistanceCalculator.formatDistance(80.0), '80 km');
    });
  });
}
