import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Isometric 3D coordinate projection and 4-tone shaded geometry primitives.
class IsoGeometry {
  const IsoGeometry({
    required this.origin,
    required this.unit,
    this.tiltOffset = 0.0,
  });

  final Offset origin;
  final double unit;
  final double tiltOffset;

  static const double _cos30 = 0.8660254;
  static const double _sin30 = 0.5;

  /// Projects a 3D isometric point `(x, y, z)` into 2D canvas coordinates.
  Offset project(double x, double y, double z) {
    final shiftedX = x + tiltOffset * 0.14;
    final sx = origin.dx + (shiftedX - y) * unit * _cos30;
    final sy = origin.dy + (shiftedX + y) * unit * _sin30 - z * unit;
    return Offset(sx, sy);
  }

  /// Draws a subtle isometric grid floor across `[-radius, radius]`.
  void drawFloorGrid(
    Canvas canvas, {
    required double radius,
    required Color lineColor,
    double step = 1.0,
  }) {
    final paint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (double i = -radius; i <= radius; i += step) {
      canvas.drawLine(project(i, -radius, 0), project(i, radius, 0), paint);
      canvas.drawLine(project(-radius, i, 0), project(radius, i, 0), paint);
    }
  }

  /// Draws a soft elliptical shadow beneath an isometric object.
  void drawGroundShadow(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double rx,
    required double ry,
    required Color color,
  }) {
    final center = project(cx, cy, 0);
    final rect = Rect.fromCenter(
      center: center,
      width: rx * unit * 2.0,
      height: ry * unit * 1.15,
    );
    canvas.drawOval(
      rect,
      Paint()
        ..color = color
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
  }

  /// Draws a 4-tone shaded isometric box from `(x, y, z)` with dimensions `(w, d, h)`.
  void drawBox(
    Canvas canvas, {
    required double x,
    required double y,
    required double z,
    required double w,
    required double d,
    required double h,
    required Color topColor,
    required Color leftColor,
    required Color rightColor,
    required Color strokeColor,
    double strokeWidth = 1.1,
  }) {
    final p001 = project(x, y, z + h);
    final p101 = project(x + w, y, z + h);
    final p111 = project(x + w, y + d, z + h);
    final p011 = project(x, y + d, z + h);

    final p100 = project(x + w, y, z);
    final p110 = project(x + w, y + d, z);
    final p010 = project(x, y + d, z);

    final topPath = Path()
      ..moveTo(p001.dx, p001.dy)
      ..lineTo(p101.dx, p101.dy)
      ..lineTo(p111.dx, p111.dy)
      ..lineTo(p011.dx, p011.dy)
      ..close();

    final leftPath = Path()
      ..moveTo(p011.dx, p011.dy)
      ..lineTo(p111.dx, p111.dy)
      ..lineTo(p110.dx, p110.dy)
      ..lineTo(p010.dx, p010.dy)
      ..close();

    final rightPath = Path()
      ..moveTo(p101.dx, p101.dy)
      ..lineTo(p111.dx, p111.dy)
      ..lineTo(p110.dx, p110.dy)
      ..lineTo(p100.dx, p100.dy)
      ..close();

    canvas.drawPath(leftPath, Paint()..color = leftColor);
    canvas.drawPath(rightPath, Paint()..color = rightColor);
    canvas.drawPath(topPath, Paint()..color = topColor);

    final stroke = Paint()
      ..color = strokeColor
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(leftPath, stroke);
    canvas.drawPath(rightPath, stroke);
    canvas.drawPath(topPath, stroke);
  }

  /// Draws an isometric cylinder / stacked coin at `(cx, cy, z)`.
  void drawCoinDisc(
    Canvas canvas, {
    required double cx,
    required double cy,
    required double z,
    required double radius,
    required double height,
    required Color topColor,
    required Color sideColor,
    required Color strokeColor,
  }) {
    final bottomCenter = project(cx, cy, z);
    final topCenter = project(cx, cy, z + height);
    final rx = radius * unit * 1.45;
    final ry = radius * unit * 0.78;

    final bodyPath = Path()
      ..moveTo(topCenter.dx - rx, topCenter.dy)
      ..lineTo(bottomCenter.dx - rx, bottomCenter.dy)
      ..arcTo(
        Rect.fromCenter(center: bottomCenter, width: rx * 2, height: ry * 2),
        math.pi,
        -math.pi,
        false,
      )
      ..lineTo(topCenter.dx + rx, topCenter.dy)
      ..close();

    canvas.drawPath(bodyPath, Paint()..color = sideColor);
    canvas.drawOval(
      Rect.fromCenter(center: topCenter, width: rx * 2, height: ry * 2),
      Paint()..color = topColor,
    );

    final stroke = Paint()
      ..color = strokeColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawPath(bodyPath, stroke);
    canvas.drawOval(
      Rect.fromCenter(center: topCenter, width: rx * 2, height: ry * 2),
      stroke,
    );
  }

  /// Draws a crisp isometric diamond / pin marker floating above `(x, y, z)`.
  void drawPinBeacon(
    Canvas canvas, {
    required double x,
    required double y,
    required double z,
    required double scale,
    required Color fillColor,
    required Color highlightColor,
    required Color ringColor,
  }) {
    final tip = project(x, y, z);
    final headCenter = Offset(tip.dx, tip.dy - 14 * scale);

    canvas.drawCircle(
      tip,
      9 * scale,
      Paint()
        ..color = ringColor.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final pinPath = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        headCenter.dx - 13 * scale,
        headCenter.dy + 4 * scale,
        headCenter.dx - 11 * scale,
        headCenter.dy - 2 * scale,
      )
      ..arcToPoint(
        Offset(headCenter.dx + 11 * scale, headCenter.dy - 2 * scale),
        radius: Radius.circular(11 * scale),
      )
      ..quadraticBezierTo(
        headCenter.dx + 13 * scale,
        headCenter.dy + 4 * scale,
        tip.dx,
        tip.dy,
      )
      ..close();

    canvas.drawPath(pinPath, Paint()..color = fillColor);
    canvas.drawCircle(
      Offset(headCenter.dx, headCenter.dy - 2 * scale),
      4.2 * scale,
      Paint()..color = highlightColor,
    );
  }
}
