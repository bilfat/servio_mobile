import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../models/onboarding_slide_model.dart';
import 'onboarding_scene_view.dart';

/// One onboarding page: illustration on top, short copy underneath.
///
/// Matches the reference layout — title first, then two or three lines of body —
/// and re-reveals its illustration whenever the page becomes active.
class OnboardingSlideCard extends StatelessWidget {
  const OnboardingSlideCard({
    super.key,
    required this.slide,
    required this.pageOffset,
    required this.isActive,
  });

  final OnboardingSlideModel slide;
  final double pageOffset;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final distance = (pageOffset - slide.index).abs().clamp(0.0, 1.0);
    final opacity = (1 - distance * 0.85).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (context, constraints) {
        final sceneHeight = (constraints.maxHeight * 0.62).clamp(190.0, 380.0);

        return SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OnboardingSceneView(
                  slide: slide,
                  playKey: isActive ? 'active-${slide.index}' : 'idle',
                  height: sceneHeight,
                ),
                const SizedBox(height: AppSpacing.xl),
                Opacity(
                  opacity: opacity,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        slide.eyebrow.toUpperCase(),
                        style: context.servioText.microLabel.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        slide.headline,
                        style: context.servioText.h1.copyWith(
                          color: colors.textPrimary,
                          height: 1.22,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        slide.description,
                        style: context.servioText.bodyPrimary.copyWith(
                          color: colors.textSecondary,
                          height: 1.55,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
