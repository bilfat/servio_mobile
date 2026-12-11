import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'onboarding_scene_palette.dart';

/// Small drawing helper handed to every onboarding scene function.
///
/// All geometry is authored in a normalized `100 x 100` box and scaled into
/// [size], so each illustration stays crisp at any stage height.
class SceneBrush {
  SceneBrush({
    required this.canvas,
    required this.size,
    required this.palette,
    required this.progress,
    required this.glow,
  });

  final Canvas canvas;
  final Size size;
  final OnboardingScenePalette palette;

  /// Entry animation progress `0..1` used for subtle scale/slide of details.
  final double progress;

  /// Pulse value `0..1` that brightens highlights when a slide is tapped.
  final double glow;

  double get _scale => math.min(size.width, size.height) / 100.0;

  Offset _p(double x, double y) {
    final dx = (size.width - 100 * _scale) / 2;
    final dy = (size.height - 100 * _scale) / 2;
    return Offset(dx + x * _scale, dy + y * _scale);
  }

  double _s(double v) => v * _scale;

  Rect box(double left, double top, double right, double bottom) =>
      Rect.fromPoints(_p(left, top), _p(right, bottom));

  /// Normalized point inside the `100 x 100` art box.
  Offset point(double x, double y) => _p(x, y);

  /// Normalized length inside the `100 x 100` art box.
  double unit(double v) => _s(v);

  /// Rounded rectangle helper.
  void roundRect(
    Rect rect,
    double radius, {
    Color? fill,
    Color? stroke,
    double strokeWidth = 1.6,
  }) {
    final r = RRect.fromRectAndRadius(rect, Radius.circular(_s(radius)));
    if (fill != null) {
      canvas.drawRRect(r, Paint()..color = fill);
    }
    if (stroke != null) {
      canvas.drawRRect(
        r,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = _s(strokeWidth)
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Circle helper.
  void circle(
    Offset center,
    double radius, {
    Color? fill,
    Color? stroke,
    double strokeWidth = 1.6,
  }) {
    if (fill != null) {
      canvas.drawCircle(center, _s(radius), Paint()..color = fill);
    }
    if (stroke != null) {
      canvas.drawCircle(
        center,
        _s(radius),
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = _s(strokeWidth),
      );
    }
  }

  /// Rounded line helper.
  void line(
    Offset from,
    Offset to, {
    required Color color,
    double width = 1.6,
  }) {
    canvas.drawLine(
      from,
      to,
      Paint()
        ..color = color
        ..strokeWidth = _s(width)
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Quadratic arc helper used for airflow, motion trails, and hoses.
  void arc(
    Offset from,
    Offset control,
    Offset to, {
    required Color color,
    double width = 1.6,
  }) {
    final path = Path()
      ..moveTo(from.dx, from.dy)
      ..quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _s(width)
        ..strokeCap = StrokeCap.round,
    );
  }

  /// Filled path from a list of normalized points, optionally closed.
  void polygon(
    List<Offset> points, {
    Color? fill,
    Color? stroke,
    bool close = true,
    double strokeWidth = 1.6,
  }) {
    if (points.isEmpty) return;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    if (close) path.close();
    if (fill != null) {
      canvas.drawPath(path, Paint()..color = fill);
    }
    if (stroke != null) {
      canvas.drawPath(
        path,
        Paint()
          ..color = stroke
          ..style = PaintingStyle.stroke
          ..strokeWidth = _s(strokeWidth)
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  /// Soft elliptical shadow under a subject, never pure black.
  void groundShadow(Offset center, double width, {double opacity = 0.16}) {
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: _s(width),
        height: _s(width * 0.20),
      ),
      Paint()..color = palette.shadow.withValues(alpha: opacity),
    );
  }

  /// Radial halo used to make a scene "light up" on entry or tap.
  void halo(Offset center, double radius, {double intensity = 1.0}) {
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.accent.withValues(alpha: 0.30 * intensity),
          palette.accent.withValues(alpha: 0.0),
        ],
      ).createShader(
        Rect.fromCircle(center: center, radius: _s(radius)),
      );
    canvas.drawCircle(center, _s(radius), paint);
  }

  /// Four-point sparkle that twinkles with [glow].
  void sparkle(Offset center, double radius, {Color? color}) {
    final tint = color ?? palette.highlight;
    final path = Path()
      ..moveTo(center.dx, center.dy - _s(radius))
      ..quadraticBezierTo(
        center.dx + _s(radius * 0.16),
        center.dy - _s(radius * 0.16),
        center.dx + _s(radius),
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + _s(radius * 0.16),
        center.dy + _s(radius * 0.16),
        center.dx,
        center.dy + _s(radius),
      )
      ..quadraticBezierTo(
        center.dx - _s(radius * 0.16),
        center.dy + _s(radius * 0.16),
        center.dx - _s(radius),
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - _s(radius * 0.16),
        center.dy - _s(radius * 0.16),
        center.dx,
        center.dy - _s(radius),
      )
      ..close();
    canvas.drawPath(path, Paint()..color = tint.withValues(alpha: 0.85));
  }

  /// Checkmark stroke used for confirmations and seals.
  void check(Offset center, double size, {required Color color}) {
    final path = Path()
      ..moveTo(center.dx - _s(size * 0.5), center.dy)
      ..lineTo(center.dx - _s(size * 0.1), center.dy + _s(size * 0.4))
      ..lineTo(center.dx + _s(size * 0.55), center.dy - _s(size * 0.42));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _s(size * 0.20)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }
}
