import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/constants/app_constants.dart';
import 'package:servio_mobile/core/utils/currency_formatter.dart';
import 'package:servio_mobile/core/utils/date_formatter.dart';

void main() {
  test('AppConstants exposes expected brand and auth constants', () {
    expect(AppConstants.brandName, 'Servio');
    expect(
      AppConstants.brandTagline,
      'More Than Service, A Better Everyday.',
    );
    expect(AppConstants.otpLength, 6);
    expect(AppConstants.otpCooldownSeconds, 30);
    expect(AppConstants.otpValiditySeconds, 300);
    expect(AppConstants.minPasswordLength, 8);
    expect(AppConstants.maxCoverageRadiusKm, 80.0);
  });

  test('CurrencyFormatter formats IDR with thousand dots', () {
    expect(CurrencyFormatter.formatIdr(0), 'Rp 0');
    expect(CurrencyFormatter.formatIdr(150000), 'Rp 150.000');
    expect(CurrencyFormatter.formatIdr(1250000), 'Rp 1.250.000');
    expect(CurrencyFormatter.formatIdr(-5000), '-Rp 5.000');
  });

  test('DateFormatter formats countdown MM:SS', () {
    expect(DateFormatter.formatCountdown(30), '00:30');
    expect(DateFormatter.formatCountdown(300), '05:00');
    expect(DateFormatter.formatCountdown(0), '00:00');
    expect(DateFormatter.formatCountdown(-5), '00:00');
  });
}
