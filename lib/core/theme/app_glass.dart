import 'package:flutter/widgets.dart';

import 'app_colors.dart';
import 'app_radius.dart';
import 'app_shadows.dart';

/// Glassmorphism and solid-surface decoration presets matching `design.md` Section 6 & 7.
class AppGlass {
  const AppGlass._();

  /// Tier 2 Frosted Glass backdrop blur sigma.
  static const double blurSigma = 16.0;

  /// Tier 3 Liquid Glass backdrop blur sigma.
  static const double liquidBlurSigma = 20.0;

  /// Standard 1dp glass/card outline width.
  static const double borderWidth = 1.0;

  /// Maximum simultaneous active `BackdropFilter` layers per screen (`design.md` Section 6).
  static const int maxActiveBlurLayersPerScreen = 2;

  /// Tier 1: Solid 120fps scrolling card surface with 1dp border.
  static BoxDecoration solidSurface(
    ServioColorTokens colors, {
    double radius = AppRadius.card,
  }) {
    return BoxDecoration(
      color: colors.surfaceCard,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: colors.border, width: borderWidth),
    );
  }

  /// Tier 2: Frosted glass overlay decoration (pair with `ClipRRect` + `BackdropFilter`).
  static BoxDecoration frostedOverlay(
    ServioColorTokens colors, {
    double radius = AppRadius.card,
  }) {
    return BoxDecoration(
      color: colors.glassFill,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: colors.glassBorder, width: borderWidth),
    );
  }

  /// Tier 3: Telegram-style full-pill floating capsule decoration.
  static BoxDecoration floatingCapsule(
    ServioColorTokens colors, {
    required bool isDark,
  }) {
    return BoxDecoration(
      color: floatingBarFill(isDark),
      borderRadius: AppRadius.pillAll,
      border: Border.all(color: colors.glassBorder, width: borderWidth),
      boxShadow: AppShadows.floatingBar(isDark),
    );
  }

  /// Capsule fill color per theme (`design.md` Section 7.1).
  static Color floatingBarFill(bool isDark) {
    return isDark
        ? ServioColorTokens.darkFloatingBarFill
        : ServioColorTokens.lightFloatingBarFill;
  }

  /// Active oval pill highlight behind selected bottom bar tab (`design.md` Section 7.1).
  static Color activePillHighlight(bool isDark) {
    return isDark
        ? ServioColorTokens.darkActivePill
        : ServioColorTokens.lightActivePill;
  }
}
