import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';

/// Bottom trust badge and subtle loading indicator shown on [SplashScreen].
class SplashFooterBadge extends StatelessWidget {
  const SplashFooterBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final fadeDuration = AppMotion.resolveDuration(context, AppMotion.comfort);

    Widget shimmerBar = Container(
      width: 68,
      height: 4,
      decoration: BoxDecoration(
        gradient: ServioColorTokens.brandGradient,
        borderRadius: AppRadius.pillAll,
      ),
    );

    if (!reduceMotion) {
      shimmerBar = shimmerBar
          .animate()
          .fadeIn(duration: fadeDuration)
          .shimmer(
            duration: const Duration(milliseconds: 1100),
            color: colors.surfaceElevated.withValues(alpha: 0.6),
          );
    }

    Widget footerContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        shimmerBar,
        const SizedBox(height: AppSpacing.md),
        Text(
          'Menyiapkan layanan di sekitarmu...',
          textAlign: TextAlign.center,
          style: context.servioText.caption.copyWith(color: colors.textMuted),
        ),
        const SizedBox(height: AppSpacing.sm),
        const StatusBadge(
          label: 'Dilindungi Escrow S-Pay • Garansi Resmi',
          tone: StatusBadgeTone.primary,
          icon: PhosphorIconsFill.shieldCheck,
          compact: true,
        ),
      ],
    );

    if (!reduceMotion) {
      footerContent = footerContent
          .animate(delay: const Duration(milliseconds: 280))
          .fadeIn(duration: fadeDuration, curve: AppMotion.easeFast);
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.xl,
      ),
      child: footerContent,
    );
  }
}
