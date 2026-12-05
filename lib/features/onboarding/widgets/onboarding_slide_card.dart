import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/onboarding_slide_model.dart';
import 'onboarding_3d_stage.dart';

/// Renders one slide page containing the 3D stage, badge, headline, copy, and trust chips.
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

    return LayoutBuilder(
      builder: (context, constraints) {
        final stageHeight = (constraints.maxHeight * 0.44).clamp(136.0, 240.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Onboarding3dStage(
                slideIndex: slide.index,
                pageOffset: pageOffset,
                stageTag: slide.stageTag,
                badgeTone: slide.badgeTone,
                height: stageHeight,
              ),
              const SizedBox(height: AppSpacing.lg),
              StatusBadge(label: slide.badge, tone: slide.badgeTone),
              const SizedBox(height: AppSpacing.sm),
              Text(
                slide.headline,
                style: context.servioText.h1.copyWith(color: colors.textPrimary),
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
        );
      },
    );
  }
}
