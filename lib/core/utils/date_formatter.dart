/// Formats durations, timestamps, and countdown timers for UI display.
class DateFormatter {
  const DateFormatter._();

  /// Formats [totalSeconds] into `MM:SS`, clamping negative values to `00:00`.
  static String formatCountdown(int totalSeconds) {
    final safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final minutes = (safeSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (safeSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  /// Formats a [DateTime] into `HH:mm WIB` clock display.
  static String formatTimeWib(DateTime timestamp) {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour:$minute WIB';
  }

  /// Calculates Merchant Operating Hours SLA deadline (Mon–Sat, 09:00–17:00, excluding Sunday).
  static DateTime addOperatingHours(
    DateTime startDate,
    int operatingHoursToAdd,
  ) {
    var result = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
      startDate.hour,
      startDate.minute,
      startDate.second,
    );
    var remainingHours = operatingHoursToAdd;

    while (remainingHours > 0) {
      if (result.weekday == DateTime.sunday) {
        final next = result.add(const Duration(days: 1));
        result = DateTime(next.year, next.month, next.day, 9, 0, 0);
        continue;
      }

      if (result.hour < 9) {
        result = DateTime(result.year, result.month, result.day, 9, 0, 0);
        continue;
      }

      if (result.hour >= 17) {
        final next = result.add(const Duration(days: 1));
        result = DateTime(next.year, next.month, next.day, 9, 0, 0);
        continue;
      }

      final hoursLeftToday = 17 - result.hour;
      if (remainingHours <= hoursLeftToday) {
        result = DateTime(
          result.year,
          result.month,
          result.day,
          result.hour + remainingHours,
          result.minute,
          result.second,
        );
        remainingHours = 0;
      } else {
        remainingHours -= hoursLeftToday;
        final next = result.add(const Duration(days: 1));
        result = DateTime(next.year, next.month, next.day, 9, 0, 0);
      }
    }

    return result;
  }

  /// Formats [dt] into Indonesian short date & WIB time, e.g. `Sen, 7 Des · 13:00 WIB`.
  static String formatDateTimeWib(DateTime dt) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayLabel = days[dt.weekday - 1];
    final monthLabel = months[dt.month - 1];
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$dayLabel, ${dt.day} $monthLabel · $hour:$minute WIB';
  }
}
