import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import 'onboarding_isometric_painters.dart';

/// Swipe-reactive 3D/isometric hero stage for each Onboarding slide.
class Onboarding3dStage extends StatefulWidget {
  const Onboarding3dStage({
    super.key,
    required this.slideIndex,
    required this.pageOffset,
    required this.stageTag,
    required this.badgeTone,
    required this.height,
  });

  final int slideIndex;
  final double pageOffset;
  final String stageTag;
  final StatusBadgeTone badgeTone;
  final double height;

  @override
  State<Onboarding3dStage> createState() => _Onboarding3dStageState();
}

class _Onboarding3dStageState extends State<Onboarding3dStage> {
  int _pulseGeneration = 0;

  void _triggerStagePulse() {
    AppMotion.selectionHaptic();
    setState(() => _pulseGeneration += 1);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final swipeDelta = (widget.pageOffset - widget.slideIndex).clamp(-1.0, 1.0);
    final scaleFactor = 1.0 - (swipeDelta.abs() * 0.05);
    final parallaxX = swipeDelta * -14.0;
    final heroDuration = AppMotion.resolveDuration(context, AppMotion.hero);
    final innerRadius = AppRadius.concentricAll(
      AppRadius.onboardingStage,
      AppSpacing.md,
    );

    final backgroundColors = widget.slideIndex.isEven
        ? [colors.skyLight, colors.sky]
        : [colors.ivory, colors.skyLight];

    Widget scene = CustomPaint(
      painter: OnboardingIsometricScenePainter(
        slideIndex: widget.slideIndex,
        swipeDelta: swipeDelta,
        colors: colors,
        isDark: isDark,
      ),
      child: const SizedBox.expand(),
    );

    if (!reduceMotion) {
      scene = scene
          .animate(key: ValueKey('iso_${widget.slideIndex}_$_pulseGeneration'))
          .fadeIn(duration: heroDuration, curve: AppMotion.easeFast)
          .scale(
            begin: const Offset(0.94, 0.94),
            end: const Offset(1.0, 1.0),
            duration: heroDuration,
            curve: AppMotion.easeHero,
          );
    }

    return Semantics(
      button: true,
      label: 'Ilustrasi interaktif ${widget.stageTag}',
      child: GestureDetector(
        onTap: _triggerStagePulse,
        child: Container(
          height: widget.height,
          width: double.infinity,
          decoration: BoxDecoration(
            borderRadius: AppRadius.onboardingStageAll,
            border: Border.all(color: colors.border),
            boxShadow: AppShadows.md(isDark),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [colors.surfaceElevated, colors.sky]
                  : backgroundColors,
            ),
          ),
          child: ClipRRect(
            borderRadius: AppRadius.onboardingStageAll,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(swipeDelta * 0.25, -0.25),
                        radius: 0.9,
                        colors: [
                          colors.primaryBright.withValues(
                            alpha: isDark ? 0.16 : 0.12,
                          ),
                          colors.background.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Transform.translate(
                    offset: Offset(parallaxX, 0),
                    child: Transform.scale(scale: scaleFactor, child: scene),
                  ),
                ),
                if (widget.slideIndex == 3)
                  Center(
                    child: Transform.translate(
                      offset: Offset(parallaxX * 0.5, -AppSpacing.sm),
                      child: _EscrowSpayShieldOverlay(
                        innerRadius: innerRadius,
                        reduceMotion: reduceMotion,
                        duration: heroDuration,
                      ),
                    ),
                  ),
                Positioned(
                  top: AppSpacing.md,
                  left: AppSpacing.md,
                  child: GlassContainer(
                    tier: GlassTier.solid,
                    borderRadius: innerRadius,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _stageIcon(widget.slideIndex),
                          size: 14,
                          color: colors.primaryBright,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          widget.stageTag,
                          style: context.servioText.microLabel.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  IconData _stageIcon(int index) {
    return switch (index) {
      0 => PhosphorIconsFill.houseLine,
      1 => PhosphorIconsFill.sparkle,
      2 => PhosphorIconsFill.mapPinLine,
      3 => PhosphorIconsFill.shieldCheck,
      _ => PhosphorIconsFill.sealCheck,
    };
  }
}

class _EscrowSpayShieldOverlay extends StatelessWidget {
  const _EscrowSpayShieldOverlay({
    required this.innerRadius,
    required this.reduceMotion,
    required this.duration,
  });

  final BorderRadius innerRadius;
  final bool reduceMotion;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    Widget shield = GlassContainer(
      tier: GlassTier.frosted,
      borderRadius: innerRadius,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/images/logo_spay.png',
            width: 34,
            height: 34,
            fit: BoxFit.contain,
            semanticLabel: 'Logo S-Pay Escrow',
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'S-Pay Escrow',
                style: context.servioText.caption.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              const StatusBadge(
                label: 'Dana Terkunci Aman',
                tone: StatusBadgeTone.success,
                icon: PhosphorIconsFill.lockKey,
                compact: true,
              ),
            ],
          ),
        ],
      ),
    );

    if (!reduceMotion) {
      shield = shield
          .animate()
          .fadeIn(duration: duration, curve: AppMotion.easeFast)
          .scale(
            begin: const Offset(0.88, 0.88),
            end: const Offset(1.0, 1.0),
            duration: duration,
            curve: AppMotion.easeHero,
          );
    }

    return shield;
  }
}
