import 'package:flutter_test/flutter_test.dart';
import 'package:servio_mobile/core/utils/form_validators.dart';

void main() {
  test('validateRequired rejects empty or whitespace and accepts text', () {
    expect(FormValidators.validateRequired(null, 'Nama'), isNotNull);
    expect(FormValidators.validateRequired('', 'Nama'), isNotNull);
    expect(FormValidators.validateRequired('   ', 'Nama'), isNotNull);
    expect(FormValidators.validateRequired('Budi Santoso', 'Nama'), isNull);
  });

  test('validateEmail rejects empty and malformed emails', () {
    expect(FormValidators.validateEmail(''), isNotNull);
    expect(FormValidators.validateEmail(null), isNotNull);
    expect(FormValidators.validateEmail('bukan-email'), isNotNull);
    expect(FormValidators.validateEmail('customer@servio.id'), isNull);
  });

  test('validatePhone enforces valid Indonesian phone numbers', () {
    expect(FormValidators.validatePhone(null), isNotNull);
    expect(FormValidators.validatePhone(''), isNotNull);
    expect(FormValidators.validatePhone('12345'), isNotNull);
    expect(FormValidators.validatePhone('081234abc90'), isNotNull);
    expect(FormValidators.validatePhone('081234567890'), isNull);
    expect(FormValidators.validatePhone('+6281234567890'), isNull);
  });

  test('validatePassword enforces min 8 chars and confirm matches', () {
    expect(FormValidators.validatePassword('1234567'), isNotNull);
    expect(FormValidators.validatePassword('12345678'), isNull);
    expect(FormValidators.validateConfirmPassword('123', '12345678'), isNotNull);
    expect(
      FormValidators.validateConfirmPassword('12345678', '12345678'),
      isNull,
    );
  });

  test('validateOtp enforces 6 digits and validateNik enforces 16 digits', () {
    expect(FormValidators.validateOtp('12345'), isNotNull);
    expect(FormValidators.validateOtp('12345a'), isNotNull);
    expect(FormValidators.validateOtp('123456'), isNull);
    expect(FormValidators.validateNik('320101'), isNotNull);
    expect(FormValidators.validateNik('320101120598000a'), isNotNull);
    expect(FormValidators.validateNik('3201011205980001'), isNull);
  });
}
