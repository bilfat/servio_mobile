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
}
