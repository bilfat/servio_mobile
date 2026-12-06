import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Corner radius tokens and concentric-radius helper (`design.md` Section 5.2).
class AppRadius {
  const AppRadius._();

  static const double xs = 8.0;
  static const double input = 14.0;
  static const double card = 16.0;
  static const double hero = 24.0;
  static const double onboardingStage = 28.0;
  static const double pill = 999.0;

  static final BorderRadius xsAll = BorderRadius.circular(xs);
  static final BorderRadius inputAll = BorderRadius.circular(input);
  static final BorderRadius cardAll = BorderRadius.circular(card);
  static final BorderRadius heroAll = BorderRadius.circular(hero);
  static final BorderRadius onboardingStageAll = BorderRadius.circular(
    onboardingStage,
  );
  static final BorderRadius pillAll = BorderRadius.circular(pill);
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(hero),
  );
  static const BorderRadius headerBottom = BorderRadius.vertical(
    bottom: Radius.circular(hero),
  );

  /// Computes inner corner radius (`max(0, outer - padding)`) for nested surfaces.
  static double concentric(double outer, double padding) {
    return math.max(0.0, outer - padding);
  }

  /// Convenience [BorderRadius] wrapper around [concentric].
  static BorderRadius concentricAll(double outer, double padding) {
    return BorderRadius.circular(concentric(outer, padding));
  }

  /// Resolves an optional scalar [radius] or falls back to [fallback] (`inputAll`).
  static BorderRadius resolve(double? radius, {BorderRadius? fallback}) {
    if (radius != null) {
      return BorderRadius.circular(radius);
    }
    return fallback ?? inputAll;
  }
}
