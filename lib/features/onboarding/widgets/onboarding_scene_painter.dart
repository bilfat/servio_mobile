import 'package:flutter/material.dart';

import '../models/onboarding_slide_model.dart';
import 'onboarding_scene_art.dart';
import 'onboarding_scene_brush.dart';
import 'onboarding_scene_palette.dart';

/// Paints one [OnboardingScene] as a backdrop-free vector illustration.
///
/// [progress] (`0..1`) drives the entry reveal — sparkles scale in, the glow
/// warms up, and a soft light sweep crosses the artwork. [pulse] (`0..1`) is a
/// tap feedback value that brightens the scene halo.
class OnboardingScenePainter extends CustomPainter {
  const OnboardingScenePainter({
    required this.scene,
    required this.palette,
    this.progress = 1.0,
    this.pulse = 0.0,
  });

  final OnboardingScene scene;
  final OnboardingScenePalette palette;
  final double progress;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOutCubic.transform(progress.clamp(0.0, 1.0));
    final brush = SceneBrush(
      canvas: canvas,
      size: size,
      palette: palette,
      progress: eased,
      glow: (eased * 0.6 + pulse * 0.4).clamp(0.0, 1.0),
    );

    canvas.save();
    // Illustrations settle in from 96% scale as they appear.
    final scale = 0.96 + eased * 0.04;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(scale);
    canvas.translate(-size.width / 2, -size.height / 2);

    drawOnboardingScene(brush, scene);
    _paintLightSweep(canvas, size, eased);
    canvas.restore();
  }

  /// A thin diagonal highlight that travels across the artwork on entry.
  void _paintLightSweep(Canvas canvas, Size size, double eased) {
    if (eased <= 0.02 || eased >= 0.99) return;
    final travel = eased * 1.6 - 0.3;
    final dx = size.width * travel;
    final rect = Rect.fromLTWH(dx - size.width * 0.16, 0, size.width * 0.16, size.height);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: 0.18 * (1 - eased)),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    canvas.save();
    canvas.translate(dx, size.height / 2);
    canvas.rotate(-0.22);
    canvas.translate(-dx, -size.height / 2);
    canvas.drawRect(rect, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant OnboardingScenePainter oldDelegate) {
    return oldDelegate.scene != scene ||
        oldDelegate.progress != progress ||
        oldDelegate.pulse != pulse ||
        oldDelegate.palette != palette;
  }
}
