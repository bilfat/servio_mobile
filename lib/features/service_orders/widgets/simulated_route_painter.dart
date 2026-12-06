import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/service_order_enums.dart';

/// Vector route painter driven purely by [ServioColorTokens] & [TrackingStatus].
class SimulatedRoutePainter extends CustomPainter {
  const SimulatedRoutePainter({
    required this.colors,
    required this.trackingStatus,
  });

  final ServioColorTokens colors;
  final TrackingStatus trackingStatus;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final gridPaint = Paint()
      ..color = colors.border.withValues(alpha: 0.45)
      ..strokeWidth = 1.0;

    for (var i = 1; i < 5; i++) {
      final y = size.height * (i / 5);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = 1; i < 6; i++) {
      final x = size.width * (i / 6);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final start = Offset(size.width * 0.14, size.height * 0.68);
    final c1 = Offset(size.width * 0.36, size.height * 0.34);
    final c2 = Offset(size.width * 0.64, size.height * 0.72);
    final end = Offset(size.width * 0.86, size.height * 0.32);

    final fullPath = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);

    final baseRoutePaint = Paint()
      ..color = colors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(fullPath, baseRoutePaint);

    final progress = switch (trackingStatus) {
      TrackingStatus.inactive => 0.0,
      TrackingStatus.departed => 0.38,
      TrackingStatus.nearby => 0.80,
      TrackingStatus.arrived => 1.0,
    };

    final metrics = fullPath.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    final activeLen = metric.length * progress;
    if (activeLen > 0) {
      final activePath = metric.extractPath(0, activeLen);
      final activePaint = Paint()
        ..color = trackingStatus == TrackingStatus.arrived
            ? colors.success
            : colors.primaryBright
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5.0
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(activePath, activePaint);
    }

    _drawPin(
      canvas,
      center: start,
      fill: colors.primary,
      ring: colors.skyLight,
      radius: 8,
    );

    _drawPin(
      canvas,
      center: end,
      fill: colors.success,
      ring: colors.successSubtle,
      radius: 9,
    );

    final tangent = metric.getTangentForOffset(activeLen);
    final techPos = tangent?.position ?? start;
    final techFill = switch (trackingStatus) {
      TrackingStatus.inactive => colors.textMuted,
      TrackingStatus.departed => colors.secondary,
      TrackingStatus.nearby => colors.warning,
      TrackingStatus.arrived => colors.success,
    };

    canvas.drawCircle(
      techPos,
      15,
      Paint()..color = techFill.withValues(alpha: 0.22),
    );
    _drawPin(
      canvas,
      center: techPos,
      fill: techFill,
      ring: ServioColorTokens.onPrimary,
      radius: 9,
    );
  }

  void _drawPin(
    Canvas canvas, {
    required Offset center,
    required Color fill,
    required Color ring,
    required double radius,
  }) {
    canvas.drawCircle(center, radius + 2.5, Paint()..color = ring);
    canvas.drawCircle(center, radius, Paint()..color = fill);
  }

  @override
  bool shouldRepaint(covariant SimulatedRoutePainter oldDelegate) {
    return oldDelegate.trackingStatus != trackingStatus ||
        oldDelegate.colors != colors;
  }
}
