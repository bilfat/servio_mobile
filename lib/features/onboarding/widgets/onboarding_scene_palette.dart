import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/onboarding_slide_model.dart';

/// Resolved color set for one onboarding illustration scene.
///
/// The scene never paints a backdrop — it only uses ink, accent, and surface
/// tones so the page gradient behind it stays visible through the artwork.
@immutable
class OnboardingScenePalette {
  const OnboardingScenePalette({
    required this.ink,
    required this.inkSoft,
    required this.accent,
    required this.accentSoft,
    required this.highlight,
    required this.surface,
    required this.shadow,
  });

  /// Primary outline ink for shapes.
  final Color ink;

  /// Secondary ink for supporting details and hairlines.
  final Color inkSoft;

  /// Dominant accent of the scene.
  final Color accent;

  /// Pale accent used for soft fills and halo strokes.
  final Color accentSoft;

  /// Warm or bright highlight (sparkles, glow, success marks).
  final Color highlight;

  /// Card/device face color that reads as "paper" on both themes.
  final Color surface;

  /// Soft shadow tint (never pure black).
  final Color shadow;

  /// Builds the palette for a slide accent from the active theme tokens.
  factory OnboardingScenePalette.resolve({
    required OnboardingAccent accent,
    required ServioColorTokens colors,
    required bool isDark,
  }) {
    final baseAccent = switch (accent) {
      OnboardingAccent.primary => isDark ? colors.primaryBright : colors.primary,
      OnboardingAccent.sky => isDark ? colors.primaryLight : colors.primaryLight,
      OnboardingAccent.ivory => colors.warning,
      OnboardingAccent.violet => colors.info,
      OnboardingAccent.success => colors.success,
    };

    return OnboardingScenePalette(
      ink: colors.textPrimary,
      inkSoft: isDark ? colors.textMuted : colors.textSecondary,
      accent: baseAccent,
      accentSoft: Color.alphaBlend(
        baseAccent.withValues(alpha: isDark ? 0.22 : 0.12),
        colors.surfaceCard,
      ),
      highlight: colors.secondary,
      surface: isDark ? colors.surfaceElevated : colors.background,
      shadow: Color.alphaBlend(
        colors.primary.withValues(alpha: isDark ? 0.20 : 0.10),
        Colors.transparent,
      ),
    );
  }

  /// Accent color used by the page background wash for this slide.
  static Color wash({
    required OnboardingAccent accent,
    required ServioColorTokens colors,
    required bool isDark,
  }) {
    return switch (accent) {
      OnboardingAccent.primary => colors.primary,
      OnboardingAccent.sky => colors.primaryLight,
      OnboardingAccent.ivory => colors.secondaryLight,
      OnboardingAccent.violet => colors.info,
      OnboardingAccent.success => colors.success,
    };
  }
}
