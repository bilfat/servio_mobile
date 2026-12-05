import 'package:flutter/material.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';

/// Multi-step progress header used across 2-step Registration and 4-step Password Reset.
class RegisterStepIndicator extends StatelessWidget {
  const RegisterStepIndicator({
    super.key,
    required this.currentStep,
    required this.stepTitles,
  });

  /// 1-based active step index.
  final int currentStep;
  final List<String> stepTitles;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final activeColor = isDark ? colors.primaryBright : colors.primary;
    final duration = AppMotion.resolveDuration(context, AppMotion.fast);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            for (int i = 0; i < stepTitles.length; i++) ...[
              Expanded(
                child: AnimatedContainer(
                  duration: duration,
                  curve: AppMotion.easeFast,
                  height: 6,
                  decoration: BoxDecoration(
                    color: (i + 1) < currentStep
                        ? colors.success
                        : (i + 1) == currentStep
                        ? activeColor
                        : colors.border,
                    borderRadius: AppRadius.pillAll,
                  ),
                ),
              ),
              if (i < stepTitles.length - 1) const SizedBox(width: AppSpacing.xs),
            ],
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Langkah $currentStep dari ${stepTitles.length}',
              style: context.servioText.caption.copyWith(
                color: activeColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (currentStep >= 1 && currentStep <= stepTitles.length)
              Flexible(
                child: Text(
                  stepTitles[currentStep - 1],
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.servioText.caption.copyWith(
                    color: colors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
