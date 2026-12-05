/// Formats numeric values into Indonesian Rupiah strings (`Rp 150.000`).
class CurrencyFormatter {
  const CurrencyFormatter._();

  /// Formats [amount] as IDR with `.` thousand separators.
  static String formatIdr(num amount) {
    final rounded = amount.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final positionFromEnd = digits.length - i;
      if (i > 0 && positionFromEnd % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    final prefix = isNegative ? '-Rp ' : 'Rp ';
    return '$prefix${buffer.toString()}';
  }
}
