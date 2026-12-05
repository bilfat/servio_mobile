import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'onboarding_isometric_primitives.dart';
import 'onboarding_isometric_scenes_extra.dart';

/// Multi-scene swipe-reactive isometric 3D [CustomPainter] for all 5 slides.
class OnboardingIsometricScenePainter extends CustomPainter {
  const OnboardingIsometricScenePainter({
    required this.slideIndex,
    required this.swipeDelta,
    required this.colors,
    required this.isDark,
  });

  final int slideIndex;
  final double swipeDelta;
  final ServioColorTokens colors;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = (size.shortestSide / 8.8).clamp(14.0, 32.0);
    final iso = IsoGeometry(
      origin: Offset(size.width * 0.5, size.height * 0.68),
      unit: unit,
      tiltOffset: swipeDelta,
    );

    iso.drawFloorGrid(
      canvas,
      radius: 3.2,
      lineColor: (isDark ? colors.primaryBright : colors.primary).withValues(
        alpha: 0.08,
      ),
      step: 0.8,
    );

    switch (slideIndex) {
      case 0:
        _paintSlide1AllInOne(canvas, iso);
      case 1:
        _paintSlide2AiDiagnostics(canvas, iso);
      case 2:
        paintSlide3LiveTracking(
          canvas,
          iso,
          colors: colors,
          swipeDelta: swipeDelta,
        );
      case 3:
        paintSlide4EscrowVault(
          canvas,
          iso,
          colors: colors,
          isDark: isDark,
          swipeDelta: swipeDelta,
        );
      default:
        paintSlide5WarrantyMediation(
          canvas,
          iso,
          colors: colors,
          isDark: isDark,
          swipeDelta: swipeDelta,
        );
    }
  }

  void _paintSlide1AllInOne(Canvas canvas, IsoGeometry iso) {
    final outline = colors.border;
    final shadow = colors.primary.withValues(alpha: isDark ? 0.22 : 0.10);

    // Base house platform
    iso.drawGroundShadow(
      canvas,
      cx: -0.6,
      cy: -0.4,
      rx: 1.5,
      ry: 1.2,
      color: shadow,
    );
    iso.drawBox(
      canvas,
      x: -2.0,
      y: -1.6,
      z: 0.0,
      w: 2.3,
      d: 2.0,
      h: 0.25,
      topColor: colors.surfaceElevated,
      leftColor: colors.surfaceSoft,
      rightColor: colors.border,
      strokeColor: outline,
    );

    // House body
    iso.drawBox(
      canvas,
      x: -1.65,
      y: -1.3,
      z: 0.25,
      w: 1.6,
      d: 1.4,
      h: 1.35,
      topColor: colors.sky,
      leftColor: colors.surfaceCard,
      rightColor: colors.skyLight,
      strokeColor: outline,
    );

    // Roof cap
    iso.drawBox(
      canvas,
      x: -1.78,
      y: -1.42,
      z: 1.6,
      w: 1.86,
      d: 1.64,
      h: 0.24,
      topColor: colors.primaryBright,
      leftColor: colors.primary,
      rightColor: colors.primaryDark,
      strokeColor: outline,
    );

    // Mounted AC unit on house wall
    iso.drawBox(
      canvas,
      x: -1.45,
      y: 0.06,
      z: 0.95,
      w: 0.85,
      d: 0.22,
      h: 0.38,
      topColor: ServioColorTokens.onPrimary,
      leftColor: colors.skyLight,
      rightColor: colors.sky,
      strokeColor: colors.primaryBright,
    );

    // Cool air arcs from AC
    final breezeOrigin = iso.project(-1.05, 0.45, 0.82);
    final breezePaint = Paint()
      ..color = colors.primaryBright.withValues(alpha: 0.65)
      ..strokeWidth = 2.0
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final offset = i * 6.0;
      canvas.drawArc(
        Rect.fromCenter(
          center: Offset(breezeOrigin.dx, breezeOrigin.dy + offset),
          width: 24.0 + i * 6,
          height: 10.0,
        ),
        0.2,
        2.5,
        false,
        breezePaint,
      );
    }

    // Official sparepart crate on right
    iso.drawGroundShadow(
      canvas,
      cx: 1.3,
      cy: 0.7,
      rx: 0.85,
      ry: 0.8,
      color: shadow,
    );
    iso.drawBox(
      canvas,
      x: 0.65,
      y: 0.15,
      z: 0.0 + (swipeDelta.abs() * 0.12),
      w: 1.15,
      d: 1.1,
      h: 0.95,
      topColor: colors.warningSubtle,
      leftColor: colors.warning.withValues(alpha: 0.85),
      rightColor: colors.warning,
      strokeColor: outline,
    );

    // Glowing connector path between house & sparepart crate
    final routePaint = Paint()
      ..color = colors.secondary
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final pStart = iso.project(-0.1, 0.4, 0.26);
    final pMid = iso.project(0.35, 0.65, 0.26);
    final pEnd = iso.project(0.65, 0.65, 0.26);
    canvas.drawPath(
      Path()
        ..moveTo(pStart.dx, pStart.dy)
        ..lineTo(pMid.dx, pMid.dy)
        ..lineTo(pEnd.dx, pEnd.dy),
      routePaint,
    );

    // Verified Technician pin floating above
    iso.drawPinBeacon(
      canvas,
      x: 0.25,
      y: -1.1,
      z: 1.15 - swipeDelta * 0.18,
      scale: 1.05,
      fillColor: colors.secondary,
      highlightColor: ServioColorTokens.onPrimary,
      ringColor: colors.primaryBright,
    );
  }

  void _paintSlide2AiDiagnostics(Canvas canvas, IsoGeometry iso) {
    final outline = colors.border;
    final shadow = colors.info.withValues(alpha: isDark ? 0.25 : 0.14);

    // Diagnostic pedestal
    iso.drawGroundShadow(
      canvas,
      cx: 0.0,
      cy: 0.0,
      rx: 1.45,
      ry: 1.25,
      color: shadow,
    );
    iso.drawBox(
      canvas,
      x: -1.1,
      y: -1.1,
      z: 0.0,
      w: 2.2,
      d: 2.2,
      h: 0.28,
      topColor: colors.surfaceElevated,
      leftColor: colors.surfaceSoft,
      rightColor: colors.border,
      strokeColor: outline,
    );

    // Electronic unit being scanned
    iso.drawBox(
      canvas,
      x: -0.75,
      y: -0.75,
      z: 0.28,
      w: 1.5,
      d: 1.5,
      h: 1.05,
      topColor: colors.sky,
      leftColor: colors.surfaceCard,
      rightColor: colors.skyLight,
      strokeColor: colors.primaryBright,
    );

    // Holographic scan cone from floating AI Bot
    final botPos = iso.project(0.0, 0.0, 2.55 - swipeDelta * 0.2);
    final scanLeft = iso.project(-0.85, 0.85, 1.32);
    final scanRight = iso.project(0.85, -0.85, 1.32);
    final scanFront = iso.project(0.85, 0.85, 1.32);

    final conePath = Path()
      ..moveTo(botPos.dx, botPos.dy)
      ..lineTo(scanLeft.dx, scanLeft.dy)
      ..lineTo(scanFront.dx, scanFront.dy)
      ..lineTo(scanRight.dx, scanRight.dy)
      ..close();

    canvas.drawPath(
      conePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            colors.info.withValues(alpha: 0.42),
            colors.primaryBright.withValues(alpha: 0.08),
          ],
        ).createShader(conePath.getBounds()),
    );

    // Floating AI Bot core cube
    iso.drawBox(
      canvas,
      x: -0.38,
      y: -0.38,
      z: 2.2 - swipeDelta * 0.2,
      w: 0.76,
      d: 0.76,
      h: 0.58,
      topColor: colors.info,
      leftColor: colors.primaryBright,
      rightColor: colors.primary,
      strokeColor: ServioColorTokens.onPrimary,
    );

    // Orbiting telemetry card cubes
    iso.drawBox(
      canvas,
      x: -1.85,
      y: 0.1,
      z: 1.05 + swipeDelta * 0.2,
      w: 0.72,
      d: 0.35,
      h: 0.55,
      topColor: colors.successSubtle,
      leftColor: colors.success,
      rightColor: colors.success.withValues(alpha: 0.75),
      strokeColor: outline,
    );
    iso.drawBox(
      canvas,
      x: 1.15,
      y: -0.65,
      z: 1.25 - swipeDelta * 0.2,
      w: 0.72,
      d: 0.35,
      h: 0.55,
      topColor: colors.secondaryLight,
      leftColor: colors.secondary,
      rightColor: colors.secondaryDark,
      strokeColor: outline,
    );
  }

  @override
  bool shouldRepaint(covariant OnboardingIsometricScenePainter oldDelegate) {
    return oldDelegate.slideIndex != slideIndex ||
        oldDelegate.swipeDelta != swipeDelta ||
        oldDelegate.colors != colors ||
        oldDelegate.isDark != isDark;
  }
}
