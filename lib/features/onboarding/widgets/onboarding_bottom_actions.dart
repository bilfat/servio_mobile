import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Bottom thumb-zone navigation for onboarding: progress dots, a primary Next /
/// Start capsule, and a quiet Skip link beneath it.
///
/// This mirrors the reference flow: dots → Next → Skip, with no competing
/// secondary CTAs. Sign-in and registration are reached from the final step.
class OnboardingBottomActions extends StatelessWidget {
  const OnboardingBottomActions({
    super.key,
    required this.slideCount,
    required this.currentIndex,
    required this.onSelectSlide,
    required this.onNextSlide,
    required this.onSkip,
  });

  final int slideCount;
  final int currentIndex;
  final ValueChanged<int> onSelectSlide;
  final VoidCallback onNextSlide;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final accent = isDark ? colors.primaryBright : colors.primary;
    final isLast = currentIndex >= slideCount - 1;
    final dotDuration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.md + MediaQuery.paddingOf(context).bottom * 0.4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            label: 'Slide ${currentIndex + 1} dari $slideCount',
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 0; i < slideCount; i++)
                  ConstrainedBox(
                    constraints: const BoxConstraints(
                      minWidth: 40,
                      minHeight: 48,
                    ),
                    child: InkWell(
                      onTap: () => onSelectSlide(i),
                      borderRadius: AppRadius.pillAll,
                      child: Center(
                        widthFactor: 1.0,
                        heightFactor: 1.0,
                        child: AnimatedContainer(
                          duration: dotDuration,
                          curve: AppMotion.easeFast,
                          width: i == currentIndex ? 26 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i == currentIndex ? accent : colors.border,
                            borderRadius: AppRadius.pillAll,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 56,
            width: double.infinity,
            child: Material(
              color: accent,
              borderRadius: AppRadius.pillAll,
              child: InkWell(
                onTap: onNextSlide,
                borderRadius: AppRadius.pillAll,
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isLast ? 'Mulai' : 'Lanjut',
                        style: context.servioText.h3.copyWith(
                          color: ServioColorTokens.onPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Icon(
                        isLast
                            ? PhosphorIconsBold.check
                            : PhosphorIconsBold.arrowRight,
                        size: 18,
                        color: ServioColorTokens.onPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: 48,
            width: double.infinity,
            child: TextButton(
              onPressed: onSkip,
              style: TextButton.styleFrom(
                foregroundColor: colors.textSecondary,
                shape: const StadiumBorder(),
              ),
              child: Text(
                'Lewati',
                style: context.servioText.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
