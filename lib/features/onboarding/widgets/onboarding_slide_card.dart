import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/onboarding_slide_model.dart';
import 'onboarding_3d_stage.dart';

/// Renders one slide page containing the editorial stage and rounded copy card.
class OnboardingSlideCard extends StatelessWidget {
  const OnboardingSlideCard({
    super.key,
    required this.slide,
    required this.pageOffset,
  });

  final OnboardingSlideModel slide;
  final double pageOffset;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;

    return LayoutBuilder(
      builder: (context, constraints) {
        final stageHeight = (constraints.maxHeight * 0.45).clamp(140.0, 250.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.xs,
            AppSpacing.lg,
            AppSpacing.md,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Onboarding3dStage(
                slideIndex: slide.index,
                pageOffset: pageOffset,
                stageTag: slide.stageTag,
                badgeTone: slide.badgeTone,
                height: stageHeight,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: AppSpacing.cardPadding,
                decoration: BoxDecoration(
                  color: colors.surfaceCard,
                  borderRadius: AppRadius.heroAll,
                  border: Border.all(color: colors.border),
                  boxShadow: AppShadows.sm(isDark),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(label: slide.badge, tone: slide.badgeTone),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      slide.headline,
                      style: context.servioText.h1.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      slide.description,
                      style: context.servioText.bodySecondary.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final chip in slide.trustChips)
                          StatusBadge(
                            label: chip,
                            tone: StatusBadgeTone.success,
                            icon: PhosphorIconsFill.checkCircle,
                            compact: true,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
