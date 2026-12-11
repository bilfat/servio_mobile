import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../models/onboarding_slide_model.dart';
import 'onboarding_scene_palette.dart';

/// Full-screen ambient gradient wash behind the onboarding pages.
///
/// The wash cross-fades between the accent of the previous and current slide as
/// the user swipes, so the background never feels static, and it stays quiet
/// enough that the vector illustration and copy keep full contrast.
class OnboardingBackdrop extends StatelessWidget {
  const OnboardingBackdrop({
    super.key,
    required this.fromAccent,
    required this.toAccent,
    required this.blend,
  });

  /// Accent of the slide being left.
  final OnboardingAccent fromAccent;

  /// Accent of the slide being entered.
  final OnboardingAccent toAccent;

  /// Cross-fade amount `0..1` (fractional page offset between the two slides).
  final double blend;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final from = OnboardingScenePalette.wash(
      accent: fromAccent,
      colors: colors,
      isDark: isDark,
    );
    final to = OnboardingScenePalette.wash(
      accent: toAccent,
      colors: colors,
      isDark: isDark,
    );

    return DecoratedBox(
      decoration: BoxDecoration(color: colors.pageCanvas(isDark)),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _WashLayer(
            accent: from,
            isDark: isDark,
            opacity: (1 - blend).clamp(0.0, 1.0),
            alignment: const Alignment(-0.9, -0.85),
            radius: 0.85,
          ),
          _WashLayer(
            accent: to,
            isDark: isDark,
            opacity: blend.clamp(0.0, 1.0),
            alignment: const Alignment(-0.9, -0.85),
            radius: 0.85,
          ),
          _WashLayer(
            accent: to,
            isDark: isDark,
            opacity: 0.6 * blend.clamp(0.0, 1.0),
            alignment: const Alignment(0.95, 0.9),
            radius: 0.9,
          ),
          // Base floor tint keeps the lower third calm for the copy block.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.center,
                end: Alignment.bottomCenter,
                colors: [
                  colors.pageCanvas(isDark).withValues(alpha: 0.0),
                  colors.pageCanvas(isDark).withValues(alpha: isDark ? 0.85 : 0.72),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WashLayer extends StatelessWidget {
  const _WashLayer({
    required this.accent,
    required this.isDark,
    required this.opacity,
    required this.alignment,
    required this.radius,
  });

  final Color accent;
  final bool isDark;
  final double opacity;
  final Alignment alignment;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: alignment,
          radius: radius,
          colors: [
            accent.withValues(alpha: (isDark ? 0.34 : 0.24) * opacity),
            accent.withValues(alpha: 0.0),
          ],
        ),
      ),
    );
  }
}
