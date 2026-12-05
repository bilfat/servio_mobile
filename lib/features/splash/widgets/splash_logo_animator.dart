import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Animated Servio brand emblem, wordmark, and tagline for [SplashScreen].
class SplashLogoAnimator extends StatelessWidget {
  const SplashLogoAnimator({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final logoDuration = AppMotion.resolveDuration(context, AppMotion.heroMin);
    final textDuration = AppMotion.resolveDuration(context, AppMotion.hero);
    final textDelay = reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 220);

    Widget logoBadge = Container(
      width: 108,
      height: 108,
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceElevated,
        borderRadius: AppRadius.heroAll,
        border: Border.all(color: colors.border),
        boxShadow: AppShadows.md(isDark),
      ),
      child: Image.asset(
        'assets/images/logo_servio.png',
        fit: BoxFit.contain,
        semanticLabel: 'Logo Servio',
      ),
    );

    if (!reduceMotion) {
      logoBadge = logoBadge
          .animate()
          .fadeIn(duration: logoDuration, curve: AppMotion.easeFast)
          .scale(
            begin: const Offset(0.85, 0.85),
            end: const Offset(1.0, 1.0),
            duration: logoDuration,
            curve: AppMotion.easeHero,
          );
    }

    Widget wordmarkAndTagline = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              AppConstants.brandName,
              style: context.servioText.displayHero.copyWith(
                color: isDark ? colors.primaryBright : colors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(bottom: AppSpacing.xs + 2),
              decoration: BoxDecoration(
                color: colors.secondary,
                borderRadius: AppRadius.pillAll,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          AppConstants.brandTagline,
          textAlign: TextAlign.center,
          style: context.servioText.bodyPrimary.copyWith(
            color: colors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );

    if (!reduceMotion) {
      wordmarkAndTagline = wordmarkAndTagline
          .animate(delay: textDelay)
          .fadeIn(duration: textDuration, curve: AppMotion.easeFast)
          .slideY(
            begin: 0.16,
            end: 0,
            duration: textDuration,
            curve: AppMotion.easeDefault,
          );
    }

    return Padding(
      padding: AppSpacing.screenHorizontal,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          logoBadge,
          const SizedBox(height: AppSpacing.xl),
          wordmarkAndTagline,
        ],
      ),
    );
  }
}
