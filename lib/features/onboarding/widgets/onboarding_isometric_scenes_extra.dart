import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import 'onboarding_isometric_primitives.dart';

/// Paints Slide 3: Isometric live city GPS tracking route and fee approval badge.
void paintSlide3LiveTracking(
  Canvas canvas,
  IsoGeometry iso, {
  required ServioColorTokens colors,
  required double swipeDelta,
}) {
  final outline = colors.border;

  iso.drawBox(
    canvas,
    x: -2.1,
    y: -1.8,
    z: 0.0,
    w: 4.2,
    d: 3.6,
    h: 0.24,
    topColor: colors.skyLight,
    leftColor: colors.surfaceSoft,
    rightColor: colors.border,
    strokeColor: outline,
  );

  iso.drawBox(
    canvas,
    x: -1.7,
    y: -1.35,
    z: 0.24,
    w: 0.85,
    d: 0.85,
    h: 1.05,
    topColor: colors.surfaceElevated,
    leftColor: colors.surfaceCard,
    rightColor: colors.sky,
    strokeColor: outline,
  );
  iso.drawBox(
    canvas,
    x: 0.9,
    y: -1.2,
    z: 0.24,
    w: 0.9,
    d: 0.8,
    h: 0.75,
    topColor: colors.surfaceElevated,
    leftColor: colors.surfaceCard,
    rightColor: colors.sky,
    strokeColor: outline,
  );

  final p0 = iso.project(-1.25, 1.05, 0.28);
  final p1 = iso.project(-0.1, 0.95, 0.28);
  final p2 = iso.project(0.2, -0.1, 0.28);
  final p3 = iso.project(1.35, 0.65, 0.28);

  final routePath = Path()
    ..moveTo(p0.dx, p0.dy)
    ..lineTo(p1.dx, p1.dy)
    ..lineTo(p2.dx, p2.dy)
    ..lineTo(p3.dx, p3.dy);

  canvas.drawPath(
    routePath,
    Paint()
      ..color = colors.primaryBright.withValues(alpha: 0.35)
      ..strokeWidth = 7.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke,
  );
  canvas.drawPath(
    routePath,
    Paint()
      ..color = colors.primaryBright
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke,
  );

  final techProgress = (0.48 - swipeDelta * 0.35).clamp(0.1, 0.9);
  final techX = -0.1 + (techProgress - 0.5) * 1.4;
  final techY = 0.35 - (techProgress - 0.5) * 0.7;
  iso.drawPinBeacon(
    canvas,
    x: techX,
    y: techY,
    z: 0.32,
    scale: 1.0,
    fillColor: colors.primaryBright,
    highlightColor: ServioColorTokens.onPrimary,
    ringColor: colors.primaryBright,
  );

  iso.drawPinBeacon(
    canvas,
    x: 1.35,
    y: 0.65,
    z: 0.32,
    scale: 1.05,
    fillColor: colors.secondary,
    highlightColor: ServioColorTokens.onPrimary,
    ringColor: colors.secondary,
  );

  final badgeCenter = iso.project(0.15, 1.4, 1.35);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: badgeCenter, width: 52, height: 34),
      const Radius.circular(AppRadius.xs),
    ),
    Paint()..color = colors.success,
  );
  canvas.drawPath(
    Path()
      ..moveTo(badgeCenter.dx - 10, badgeCenter.dy)
      ..lineTo(badgeCenter.dx - 2, badgeCenter.dy + 8)
      ..lineTo(badgeCenter.dx + 12, badgeCenter.dy - 7),
    Paint()
      ..color = ServioColorTokens.onPrimary
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke,
  );
}

/// Paints Slide 4: Isometric Escrow S-Pay vault podium and stacked coins.
void paintSlide4EscrowVault(
  Canvas canvas,
  IsoGeometry iso, {
  required ServioColorTokens colors,
  required bool isDark,
  required double swipeDelta,
}) {
  final outline = colors.border;
  final shadow = colors.primary.withValues(alpha: isDark ? 0.25 : 0.12);

  iso.drawGroundShadow(
    canvas,
    cx: 0.0,
    cy: 0.0,
    rx: 1.8,
    ry: 1.4,
    color: shadow,
  );
  iso.drawBox(
    canvas,
    x: -1.6,
    y: -1.4,
    z: 0.0,
    w: 3.2,
    d: 2.8,
    h: 0.32,
    topColor: colors.surfaceElevated,
    leftColor: colors.surfaceSoft,
    rightColor: colors.border,
    strokeColor: outline,
  );

  iso.drawBox(
    canvas,
    x: -1.2,
    y: -1.0,
    z: 0.32,
    w: 2.4,
    d: 2.0,
    h: 1.65,
    topColor: colors.sky.withValues(alpha: 0.45),
    leftColor: colors.primaryBright.withValues(alpha: 0.16),
    rightColor: colors.primary.withValues(alpha: 0.22),
    strokeColor: colors.primaryBright.withValues(alpha: 0.65),
  );

  for (int i = 0; i < 3; i++) {
    iso.drawCoinDisc(
      canvas,
      cx: -1.55,
      cy: 0.75,
      z: 0.35 + i * 0.22 + swipeDelta.abs() * 0.08,
      radius: 0.42,
      height: 0.15,
      topColor: colors.warningSubtle,
      sideColor: colors.warning,
      strokeColor: colors.warning,
    );
  }

  for (int i = 0; i < 2; i++) {
    iso.drawCoinDisc(
      canvas,
      cx: 1.5,
      cy: -0.5,
      z: 0.35 + i * 0.22,
      radius: 0.38,
      height: 0.15,
      topColor: colors.successSubtle,
      sideColor: colors.success,
      strokeColor: colors.success,
    );
  }
}

/// Paints Slide 5: Isometric digital warranty certificate and mediation balance scale.
void paintSlide5WarrantyMediation(
  Canvas canvas,
  IsoGeometry iso, {
  required ServioColorTokens colors,
  required bool isDark,
  required double swipeDelta,
}) {
  final outline = colors.border;
  final shadow = colors.secondary.withValues(alpha: isDark ? 0.22 : 0.10);

  iso.drawGroundShadow(
    canvas,
    cx: 0.0,
    cy: 0.0,
    rx: 1.7,
    ry: 1.4,
    color: shadow,
  );
  iso.drawBox(
    canvas,
    x: -1.45,
    y: -1.15,
    z: 0.0,
    w: 2.9,
    d: 2.3,
    h: 0.3,
    topColor: colors.surfaceElevated,
    leftColor: colors.surfaceSoft,
    rightColor: colors.border,
    strokeColor: outline,
  );

  iso.drawBox(
    canvas,
    x: -1.1,
    y: -0.85,
    z: 0.3,
    w: 2.2,
    d: 0.35,
    h: 1.55,
    topColor: colors.primaryBright,
    leftColor: colors.surfaceCard,
    rightColor: colors.skyLight,
    strokeColor: colors.primaryBright,
  );

  iso.drawCoinDisc(
    canvas,
    cx: 0.65,
    cy: -0.35,
    z: 0.55,
    radius: 0.42,
    height: 0.14,
    topColor: colors.warningSubtle,
    sideColor: colors.warning,
    strokeColor: colors.warning,
  );

  final pivot = iso.project(0.0, 0.85, 1.45);
  final leftPan = iso.project(-0.95, 0.85, 1.15 + swipeDelta * 0.18);
  final rightPan = iso.project(0.95, 0.85, 1.15 - swipeDelta * 0.18);

  final scalePaint = Paint()
    ..color = colors.primaryBright
    ..strokeWidth = 2.6
    ..strokeCap = StrokeCap.round;
  canvas.drawLine(iso.project(0.0, 0.85, 0.32), pivot, scalePaint);
  canvas.drawLine(
    Offset(leftPan.dx, pivot.dy),
    Offset(rightPan.dx, pivot.dy),
    scalePaint,
  );
  canvas.drawLine(Offset(leftPan.dx, pivot.dy), leftPan, scalePaint);
  canvas.drawLine(Offset(rightPan.dx, pivot.dy), rightPan, scalePaint);

  canvas.drawCircle(leftPan, 8.0, Paint()..color = colors.success);
  canvas.drawCircle(rightPan, 8.0, Paint()..color = colors.secondary);
  canvas.drawCircle(pivot, 5.0, Paint()..color = colors.warning);
}
