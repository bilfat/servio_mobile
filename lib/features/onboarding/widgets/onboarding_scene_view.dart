import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_theme.dart';
import '../models/onboarding_slide_model.dart';
import 'onboarding_scene_painter.dart';
import 'onboarding_scene_palette.dart';

/// Animated vector illustration for one onboarding slide.
///
/// The painter is backdrop-free: it floats on the page's gradient wash. Each
/// time [playKey] changes (slide entered or was tapped), the reveal animation
/// replays so the artwork "lights up".
class OnboardingSceneView extends StatefulWidget {
  const OnboardingSceneView({
    super.key,
    required this.slide,
    required this.playKey,
    this.height = 260,
  });

  final OnboardingSlideModel slide;

  /// Change this value to replay the entry animation.
  final Object playKey;

  final double height;

  @override
  State<OnboardingSceneView> createState() => _OnboardingSceneViewState();
}

class _OnboardingSceneViewState extends State<OnboardingSceneView> {
  Timer? _pulseTimer;

  void _pulse() {
    if (_pulseTimer != null) return;
    AppMotion.lightHaptic();
    setState(() => _pulseTimer = Timer(const Duration(milliseconds: 620), () {
      if (!mounted) return;
      setState(() => _pulseTimer = null);
    }));
  }

  @override
  void dispose() {
    _pulseTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final reduceMotion = AppMotion.shouldReduceMotion(context);
    final palette = OnboardingScenePalette.resolve(
      accent: widget.slide.accent,
      colors: colors,
      isDark: isDark,
    );

    return Semantics(
      button: true,
      label: 'Ilustrasi ${widget.slide.eyebrow}',
      child: GestureDetector(
        onTap: _pulse,
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: CustomPaint(
            painter: OnboardingScenePainter(
              scene: widget.slide.scene,
              palette: palette,
              progress: 1.0,
              pulse: _pulseTimer != null ? 1.0 : 0.0,
            ),
            child: const SizedBox.expand(),
          )
              .animate(key: ValueKey(widget.playKey))
              .fadeIn(
                duration: reduceMotion
                    ? Duration.zero
                    : const Duration(milliseconds: 420),
                curve: Curves.easeOut,
              )
              .scale(
                begin: const Offset(0.94, 0.94),
                end: const Offset(1, 1),
                duration: reduceMotion
                    ? Duration.zero
                    : AppMotion.heroMax,
                curve: Curves.easeOutBack,
              ),
        ),
      ),
    );
  }
}
