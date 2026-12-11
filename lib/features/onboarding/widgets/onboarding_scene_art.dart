import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/onboarding_slide_model.dart';
import 'onboarding_scene_brush.dart';

/// Draws the vector scene for [scene] into the brush canvas.
///
/// Every scene is authored inside a normalized `100 x 100` box, paints no
/// backdrop, and keeps its silhouette inside `x: 6..94` so the page gradient
/// remains visible around the artwork.
void drawOnboardingScene(SceneBrush b, OnboardingScene scene) {
  switch (scene) {
    case OnboardingScene.repair:
      _drawRepair(b);
    case OnboardingScene.worker:
      _drawWorker(b);
    case OnboardingScene.parts:
      _drawParts(b);
    case OnboardingScene.escrow:
      _drawEscrow(b);
    case OnboardingScene.delivery:
      _drawDelivery(b);
  }
}

/// Slide 1 — a serviced air conditioner with a wrench, airflow, and a check seal.
void _drawRepair(SceneBrush b) {
  final palette = b.palette;
  b.halo(b.point(50, 44), 52, intensity: 0.55 + b.glow * 0.45);
  b.groundShadow(b.point(50, 86), 56);

  // Indoor unit body.
  b.roundRect(
    b.box(18, 26, 76, 60),
    11,
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 2.0,
  );
  // Louver grille.
  b.roundRect(b.box(24, 48, 70, 54), 3, fill: palette.accentSoft);
  b.line(
    b.point(27, 51),
    b.point(67, 51),
    color: palette.accent.withValues(alpha: 0.45),
    width: 1.4,
  );
  // Status dot.
  b.circle(b.point(68, 35), 1.8, fill: palette.highlight);

  // Hairline crack across the face.
  b.polygon(
    [b.point(34, 32), b.point(40, 38), b.point(37, 40), b.point(43, 46)],
    stroke: palette.highlight,
    close: false,
    strokeWidth: 2.0,
  );

  // Airflow streams.
  for (var i = 0; i < 3; i++) {
    final x = 52.0 + i * 6.0;
    b.arc(
      b.point(x, 62),
      b.point(x + 10, 66),
      b.point(x + 6, 74),
      color: palette.accent.withValues(alpha: 0.55 - i * 0.12),
      width: 2.0,
    );
  }

  // Wrench.
  b.line(b.point(62, 44), b.point(84, 70), color: palette.ink, width: 4.2);
  b.circle(b.point(85, 70), 5.2, stroke: palette.ink, strokeWidth: 3.2);
  b.circle(b.point(62, 42), 3.6, stroke: palette.ink, strokeWidth: 3.0);

  // Check seal.
  final seal = b.point(25, 75);
  b.circle(seal, 9, fill: palette.accent);
  b.check(seal, 9, color: Colors.white);

  // Sparkles.
  b.sparkle(b.point(87, 21), 4.2);
  b.sparkle(b.point(12, 24), 2.8, color: palette.accent);
  b.sparkle(b.point(90, 42), 2.2, color: palette.accent);
}

/// Slide 2 — a technician with a route pin and a schedule chip.
void _drawWorker(SceneBrush b) {
  final palette = b.palette;
  b.halo(b.point(50, 48), 46, intensity: 0.5 + b.glow * 0.5);
  b.groundShadow(b.point(50, 86), 46);

  // Dashed route leading to the technician.
  for (var i = 0; i < 4; i++) {
    final x = 10.0 + i * 5.0;
    final y = 62.0 - i * 3.0;
    b.line(
      b.point(x, y),
      b.point(x + 2.6, y),
      color: palette.accent.withValues(alpha: 0.7),
      width: 2.2,
    );
  }
  b.circle(b.point(11, 61), 3, fill: palette.accent);

  // Legs.
  b.line(b.point(44, 68), b.point(42, 82), color: palette.ink, width: 3.4);
  b.line(b.point(54, 68), b.point(58, 82), color: palette.ink, width: 3.4);

  // Torso.
  b.roundRect(
    b.box(40, 46, 58, 70),
    8,
    fill: palette.accent,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  b.roundRect(
    b.box(46, 54, 52, 58),
    2,
    fill: Colors.white.withValues(alpha: 0.9),
  );

  // Arms.
  b.line(b.point(40, 52), b.point(29, 60), color: palette.ink, width: 3.2);
  b.line(b.point(58, 52), b.point(68, 58), color: palette.ink, width: 3.2);

  // Head and cap.
  final head = b.point(49, 37);
  b.circle(head, 7, fill: palette.surface, stroke: palette.ink, strokeWidth: 1.8);
  b.arc(
    b.point(42, 33),
    b.point(49, 22),
    b.point(56, 33),
    color: palette.ink,
    width: 2.4,
  );

  // Location pin.
  final pin = b.point(49, 13);
  b.circle(pin, 5.4, fill: palette.highlight);
  b.polygon(
    [b.point(46.5, 15), b.point(53.5, 15), b.point(50, 22)],
    fill: palette.highlight,
  );
  b.circle(pin, 2.0, fill: Colors.white);

  // Schedule chip.
  b.roundRect(
    b.box(70, 30, 92, 46),
    6,
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  b.circle(b.point(77, 38), 1.8, fill: palette.ink);
  b.line(b.point(81, 36), b.point(87, 36), color: palette.inkSoft, width: 1.4);
  b.line(b.point(81, 41), b.point(86, 41), color: palette.inkSoft, width: 1.4);

  b.sparkle(b.point(26, 26), 3.0, color: palette.accent);
  b.sparkle(b.point(88, 62), 3.4);
}

/// Slide 3 — an open parts box with a gear, a bolt, and a shield seal.
void _drawParts(SceneBrush b) {
  final palette = b.palette;
  b.halo(b.point(52, 46), 48, intensity: 0.5 + b.glow * 0.5);
  b.groundShadow(b.point(52, 86), 50);

  // Gear.
  final gear = b.point(45, 35);
  b.circle(
    gear,
    8.5,
    fill: palette.accentSoft,
    stroke: palette.accent,
    strokeWidth: 2.0,
  );
  b.circle(gear, 3.0, fill: palette.surface, stroke: palette.accent, strokeWidth: 1.6);
  for (var i = 0; i < 8; i++) {
    final angle = i * math.pi / 4;
    final inner = Offset(
      gear.dx + b.unit(8.0) * math.cos(angle),
      gear.dy + b.unit(8.0) * math.sin(angle),
    );
    final outer = Offset(
      gear.dx + b.unit(11.0) * math.cos(angle),
      gear.dy + b.unit(11.0) * math.sin(angle),
    );
    b.line(inner, outer, color: palette.accent, width: 2.2);
  }

  // Bolt.
  b.roundRect(
    b.box(58, 30, 66, 46),
    3,
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  for (var i = 0; i < 3; i++) {
    final y = 34.0 + i * 4.0;
    b.line(b.point(60, y), b.point(64, y), color: palette.inkSoft, width: 1.2);
  }

  // Open box.
  b.polygon(
    [b.point(30, 50), b.point(70, 50), b.point(66, 82), b.point(34, 82)],
    fill: palette.accentSoft,
    stroke: palette.ink,
    strokeWidth: 2.0,
  );
  b.polygon(
    [b.point(30, 50), b.point(40, 40), b.point(50, 50)],
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  b.polygon(
    [b.point(70, 50), b.point(62, 40), b.point(50, 50)],
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  b.line(
    b.point(50, 50),
    b.point(50, 82),
    color: palette.ink.withValues(alpha: 0.35),
    width: 1.4,
  );

  // Shield seal.
  final shield = b.point(79, 68);
  b.circle(shield, 9.4, fill: palette.accent);
  b.check(shield, 9, color: Colors.white);

  b.sparkle(b.point(22, 32), 3.2);
  b.sparkle(b.point(86, 24), 2.6, color: palette.accent);
}

/// Slide 4 — an escrow card with a lock and a coin stack.
void _drawEscrow(SceneBrush b) {
  final palette = b.palette;
  b.halo(b.point(46, 50), 50, intensity: 0.5 + b.glow * 0.5);
  b.groundShadow(b.point(50, 86), 48);

  // Vault card.
  b.roundRect(
    b.box(16, 30, 68, 74),
    12,
    fill: palette.accent,
    stroke: palette.ink,
    strokeWidth: 2.0,
  );
  b.roundRect(
    b.box(16, 30, 68, 44),
    12,
    fill: Colors.white.withValues(alpha: 0.10),
  );
  // Chip.
  b.roundRect(
    b.box(24, 38, 34, 45),
    2.5,
    fill: Colors.white.withValues(alpha: 0.85),
  );
  b.line(b.point(29, 38), b.point(29, 45), color: palette.accent, width: 1.2);
  // Masked digits.
  for (var i = 0; i < 4; i++) {
    b.circle(
      b.point(25.0 + i * 5.0, 55),
      1.6,
      fill: Colors.white.withValues(alpha: 0.7),
    );
  }

  // Lock.
  b.roundRect(
    b.box(36, 56, 52, 68),
    4,
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  b.arc(
    b.point(39, 50),
    b.point(44, 42),
    b.point(49, 50),
    color: palette.ink,
    width: 2.4,
  );
  b.circle(b.point(44, 62), 2.0, fill: palette.accent);

  // Coin stack.
  for (var i = 0; i < 3; i++) {
    final y = 68.0 - i * 5.0;
    b.circle(b.point(84, y + 2.5), 6.0, fill: palette.highlight);
    b.circle(
      b.point(84, y + 2.5),
      3.4,
      stroke: Colors.white.withValues(alpha: 0.75),
      strokeWidth: 1.4,
    );
  }

  b.sparkle(b.point(81, 25), 3.8);
  b.sparkle(b.point(14, 22), 2.6, color: palette.accent);
  b.sparkle(b.point(74, 48), 2.0, color: palette.accent);
}

/// Slide 5 — a parcel with motion trails and delivery confirmation seals.
void _drawDelivery(SceneBrush b) {
  final palette = b.palette;
  b.halo(b.point(52, 46), 46, intensity: 0.5 + b.glow * 0.5);
  b.groundShadow(b.point(52, 86), 48);

  // Motion trails.
  for (var i = 0; i < 3; i++) {
    final y = 54.0 + i * 10.0;
    b.line(
      b.point(6 + i * 2.0, y),
      b.point(24 - i * 2.0, y),
      color: palette.accent.withValues(alpha: 0.65 - i * 0.15),
      width: 2.6,
    );
  }

  // Parcel body.
  b.polygon(
    [b.point(32, 48), b.point(70, 48), b.point(70, 82), b.point(32, 82)],
    fill: palette.accentSoft,
    stroke: palette.ink,
    strokeWidth: 2.0,
  );
  // Parcel top face.
  b.polygon(
    [b.point(32, 48), b.point(40, 38), b.point(78, 38), b.point(70, 48)],
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 2.0,
  );
  // Tape.
  b.polygon(
    [b.point(48, 38), b.point(56, 38), b.point(56, 82), b.point(48, 82)],
    fill: palette.accent.withValues(alpha: 0.35),
  );

  // Delivery confirmation seal.
  final seal = b.point(80, 32);
  b.circle(seal, 10, fill: palette.accent);
  b.check(seal, 10, color: Colors.white);

  // Warranty seal.
  final shield = b.point(21, 36);
  b.circle(
    shield,
    8.0,
    fill: palette.surface,
    stroke: palette.ink,
    strokeWidth: 1.8,
  );
  b.check(shield, 8, color: palette.accent);

  b.sparkle(b.point(26, 18), 2.8);
  b.sparkle(b.point(83, 60), 2.4, color: palette.accent);
}
