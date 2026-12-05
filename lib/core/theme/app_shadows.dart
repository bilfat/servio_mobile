import 'package:flutter/widgets.dart';

import 'app_colors.dart';

/// Soft blue-tinted shadows for Light Mode and border-led depth for Dark Mode (`design.md` 5.3).
class AppShadows {
  const AppShadows._();

  /// Subtle card elevation shadow (`Offset(0, 2)`, blur `8`, `#0F4C81` at 5%).
  static List<BoxShadow> sm(bool isDark) {
    if (isDark) return const <BoxShadow>[];
    return [
      BoxShadow(
        color: ServioColorTokens.shadowTint.withValues(alpha: 0.05),
        offset: const Offset(0, 2),
        blurRadius: 8.0,
      ),
    ];
  }

  /// Medium elevated card shadow (`Offset(0, 8)`, blur `18`, `#0F4C81` at 8%).
  static List<BoxShadow> md(bool isDark) {
    if (isDark) return const <BoxShadow>[];
    return [
      BoxShadow(
        color: ServioColorTokens.shadowTint.withValues(alpha: 0.08),
        offset: const Offset(0, 8),
        blurRadius: 18.0,
      ),
    ];
  }

  /// Large floating bar / modal shadow (`Offset(0, 14)`, blur `28`, `#0F4C81` at 12%).
  static List<BoxShadow> lg(bool isDark) {
    if (isDark) return const <BoxShadow>[];
    return [
      BoxShadow(
        color: ServioColorTokens.shadowTint.withValues(alpha: 0.12),
        offset: const Offset(0, 14),
        blurRadius: 28.0,
      ),
    ];
  }

  /// Standard card shadow (`sm` in Light Mode, empty in Dark Mode).
  static List<BoxShadow> card(bool isDark) => sm(isDark);

  /// Floating bottom bar / overlay shadow (`lg` in Light Mode, empty in Dark Mode).
  static List<BoxShadow> floatingBar(bool isDark) => lg(isDark);
}
