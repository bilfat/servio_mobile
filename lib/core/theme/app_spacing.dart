import 'package:flutter/widgets.dart';

/// Spacing scale (4dp/8dp grid) and floating-bar clearance helpers (`design.md` Section 5.1).
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 20.0;
  static const double xxl = 24.0;

  /// Standard height of the Telegram-style floating bottom bar.
  static const double floatingBarHeight = 64.0;

  /// Base scroll clearance above the floating bottom bar before adding system safe-area bottom.
  static const double bottomNavBaseClearance = 96.0;

  /// Standard horizontal screen margin.
  static const EdgeInsets screenHorizontal = EdgeInsets.symmetric(
    horizontal: lg,
  );

  /// Standard internal card padding.
  static const EdgeInsets cardPadding = EdgeInsets.all(lg);

  /// Hero card / modal / bottom sheet padding.
  static const EdgeInsets heroPadding = EdgeInsets.all(xl);

  /// Bottom scroll padding so the last item never hides beneath the floating bottom bar.
  static double bottomNavClearance(BuildContext context) {
    return bottomNavBaseClearance + MediaQuery.paddingOf(context).bottom;
  }
}
