import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_motion.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';

/// 3-stage parabolic "Fly-to-Cart" overlay animation mirroring `FlyToCart.tsx`.
///
/// Stage 1 (`0..320ms`): lifts `-56px` toward target, scales `1.0 -> 1.12`, rotates `-0.1 rad`.
/// Stage 2 (`320..760ms`): quadratic Bezier arc into `targetCartKey`, scales `1.12 -> 0.22`,
/// rotates `2 * pi`, and fades `1.0 -> 0.15`.
/// Stage 3 (landing): removes the [OverlayEntry], increments [cartBounceTick], and invokes `onLanded`.
class FlyToCartOverlay {
  const FlyToCartOverlay._();

  static const Duration _totalDuration = Duration(milliseconds: 760);
  static const double _stage1Fraction = 320.0 / 760.0;
  static const double _badgeSize = 56.0;

  /// Incremented whenever a cart flight completes (or skips via reduced motion)
  /// so header cart icons can trigger a synchronized bounce reaction.
  static final ValueNotifier<int> cartBounceTick = ValueNotifier<int>(0);

  /// Launches a parabolic fly-to-cart token from [sourceKey] to [targetCartKey].
  static void launch(
    BuildContext context, {
    GlobalKey? sourceKey,
    required GlobalKey? targetCartKey,
    required String label,
    String domainId = 'sparepart',
    VoidCallback? onLanded,
  }) {
    final overlay = Overlay.maybeOf(context);
    final targetContext = targetCartKey?.currentContext;
    if (AppMotion.shouldReduceMotion(context) ||
        overlay == null ||
        targetContext == null) {
      cartBounceTick.value++;
      onLanded?.call();
      return;
    }

    final overlayBox = overlay.context.findRenderObject() as RenderBox?;
    final targetBox = targetContext.findRenderObject() as RenderBox?;
    if (overlayBox == null ||
        !overlayBox.hasSize ||
        targetBox == null ||
        !targetBox.hasSize ||
        !targetBox.attached) {
      cartBounceTick.value++;
      onLanded?.call();
      return;
    }

    final targetCenter = overlayBox.globalToLocal(
      targetBox.localToGlobal(targetBox.size.center(Offset.zero)),
    );

    Offset startCenter = overlayBox.size.center(Offset.zero);
    final sourceBox = sourceKey?.currentContext?.findRenderObject() as RenderBox?;
    if (sourceBox != null && sourceBox.hasSize && sourceBox.attached) {
      startCenter = overlayBox.globalToLocal(
        sourceBox.localToGlobal(sourceBox.size.center(Offset.zero)),
      );
    }

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyToCartActor(
        startCenter: startCenter,
        targetCenter: targetCenter,
        label: label,
        domainId: domainId,
        onComplete: () {
          if (entry.mounted) {
            entry.remove();
          }
          cartBounceTick.value++;
          onLanded?.call();
        },
      ),
    );
    overlay.insert(entry);
  }
}

class _FlyToCartActor extends StatefulWidget {
  const _FlyToCartActor({
    required this.startCenter,
    required this.targetCenter,
    required this.label,
    required this.domainId,
    required this.onComplete,
  });

  final Offset startCenter;
  final Offset targetCenter;
  final String label;
  final String domainId;
  final VoidCallback onComplete;

  @override
  State<_FlyToCartActor> createState() => _FlyToCartActorState();
}

class _FlyToCartActorState extends State<_FlyToCartActor>
    with SingleTickerProviderStateMixin {
  static const Curve _stage1Curve = Curves.easeOutCubic;
  static const Curve _stage2Curve = Cubic(0.25, 0.85, 0.35, 1.0);

  late final AnimationController _controller;
  late final Offset _apex;
  late final Offset _controlPoint;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final start = widget.startCenter;
    final target = widget.targetCenter;
    final apexX = start.dx + (target.dx - start.dx) * 0.12;
    final apexY = start.dy > 24.0
        ? math.max(24.0, start.dy - 56.0)
        : start.dy - 56.0;
    _apex = Offset(apexX, apexY);
    _controlPoint = Offset(
      (_apex.dx + target.dx) * 0.5,
      math.min(_apex.dy, target.dy) - 48.0,
    );

    _controller = AnimationController(
      vsync: this,
      duration: FlyToCartOverlay._totalDuration,
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && !_completed) {
        _completed = true;
        widget.onComplete();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _completed = true;
    _controller.dispose();
    super.dispose();
  }

  Offset _quadraticBezier(Offset p0, Offset p1, Offset p2, double t) {
    final inv = 1.0 - t;
    return Offset(
      inv * inv * p0.dx + 2.0 * inv * t * p1.dx + t * t * p2.dx,
      inv * inv * p0.dy + 2.0 * inv * t * p1.dy + t * t * p2.dy,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final palette = ServioDomainPalette.resolve(colors, widget.domainId);
    const halfBadge = FlyToCartOverlay._badgeSize * 0.5;

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = _controller.value;
          final Offset pos;
          final double scale;
          final double rotation;
          final double opacity;

          if (t <= FlyToCartOverlay._stage1Fraction) {
            final s1 = _stage1Curve.transform(
              (t / FlyToCartOverlay._stage1Fraction).clamp(0.0, 1.0),
            );
            pos = Offset.lerp(widget.startCenter, _apex, s1)!;
            scale = lerpDouble(1.0, 1.12, s1)!;
            rotation = lerpDouble(0.0, -0.1, s1)!;
            opacity = 1.0;
          } else {
            final s2 = _stage2Curve.transform(
              ((t - FlyToCartOverlay._stage1Fraction) /
                      (1.0 - FlyToCartOverlay._stage1Fraction))
                  .clamp(0.0, 1.0),
            );
            pos = _quadraticBezier(_apex, _controlPoint, widget.targetCenter, s2);
            scale = lerpDouble(1.12, 0.22, s2)!;
            rotation = lerpDouble(-0.1, 2.0 * math.pi, s2)!;
            opacity = lerpDouble(1.0, 0.15, s2)!;
          }

          return Stack(
            children: [
              Positioned(
                left: pos.dx - halfBadge,
                top: pos.dy - halfBadge,
                width: FlyToCartOverlay._badgeSize,
                height: FlyToCartOverlay._badgeSize,
                child: Opacity(
                  opacity: opacity.clamp(0.0, 1.0),
                  child: Transform.rotate(
                    angle: rotation,
                    child: Transform.scale(scale: scale, child: child),
                  ),
                ),
              ),
            ],
          );
        },
        child: Semantics(
          label: widget.label,
          excludeSemantics: true,
          child: Container(
            decoration: BoxDecoration(
              color: colors.surfaceCard,
              borderRadius: AppRadius.cardAll,
              border: Border.all(color: palette.foreground, width: 1.5),
              boxShadow: AppShadows.md(isDark),
            ),
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: palette.background,
                borderRadius: AppRadius.concentricAll(
                  AppRadius.card,
                  AppSpacing.xs,
                ),
              ),
              child: Center(
                child: Icon(
                  PhosphorIconsFill.shoppingBag,
                  size: 24,
                  color: palette.foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
