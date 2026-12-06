import 'indonesia_regions_mock.dart';

/// Global non-theme application constants for Servio mobile.
class AppConstants {
  const AppConstants._();

  static const String brandName = 'Servio';
  static const String brandTagline = 'More Than Service, A Better Everyday.';

  static const int otpLength = 6;
  static const int otpCooldownSeconds = 30;
  static const int otpValiditySeconds = 300;
  static const int minPasswordLength = 8;
  static const double maxCoverageRadiusKm = 80.0;

  /// Official city coverage options shared by Location Picker & Service Detail.
  static const List<OfficialCity> officialCities =
      IndonesiaRegionsMock.officialCities;
}
