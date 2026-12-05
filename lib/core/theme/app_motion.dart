import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Animation durations, easing curves, reduced-motion & haptic helpers (`design.md` Section 9).
class AppMotion {
  const AppMotion._();

  /// Instant / micro interactions (`80ms - 120ms`, button press & toggles).
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration instantMin = Duration(milliseconds: 80);
  static const Duration instantMax = Duration(milliseconds: 120);

  /// Fast transitions (`180ms`, bottom bar active pill & tab switches).
  static const Duration fast = Duration(milliseconds: 180);

  /// Default UI transitions (`220ms`, expandable cards & filter chips).
  static const Duration defaultDuration = Duration(milliseconds: 220);

  /// Comfort / sheet transitions (`280ms - 360ms`, bottom sheets & page routes).
  static const Duration comfort = Duration(milliseconds: 320);
  static const Duration comfortMin = Duration(milliseconds: 280);
  static const Duration comfortMax = Duration(milliseconds: 360);

  /// Hero / onboarding entrances (`450ms - 600ms`, splash & onboarding stages).
  static const Duration hero = Duration(milliseconds: 500);
  static const Duration heroMin = Duration(milliseconds: 450);
  static const Duration heroMax = Duration(milliseconds: 600);

  static const Curve easeInstant = Curves.easeOut;
  static const Curve easeFast = Curves.easeOutCubic;
  static const Curve easeDefault = Cubic(0.16, 1.0, 0.3, 1.0);
  static const Curve easeComfort = Curves.easeOutQuart;
  static const Curve easeHero = Curves.easeOutBack;

  /// Selection tick for bottom bar tabs and filter chips.
  static Future<void> selectionHaptic() => HapticFeedback.selectionClick();

  /// Light impact for add-to-cart, send message, or worker readiness toggle.
  static Future<void> lightHaptic() => HapticFeedback.lightImpact();

  /// Medium impact for fee approval, payment, job completion, or rejection.
  static Future<void> mediumHaptic() => HapticFeedback.mediumImpact();

  /// Returns `true` when OS reduced-motion accessibility preference is enabled.
  static bool shouldReduceMotion(BuildContext context) {
    return MediaQuery.disableAnimationsOf(context);
  }

  /// Collapses duration to [Duration.zero] when reduced motion is enabled.
  static Duration resolveDuration(BuildContext context, Duration normal) {
    return shouldReduceMotion(context) ? Duration.zero : normal;
  }
}
