import 'dart:ui';

import 'package:flutter/material.dart';

import '../../core/theme/app_glass.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_theme.dart';

/// Visual surface tiers from `docs/design.md` Section 6.
enum GlassTier {
  /// Tier 1: Opaque card surface optimized for 120fps scrolling lists.
  solid,

  /// Tier 2: Frosted `BackdropFilter` overlay for sticky bars and overlays.
  frosted,

  /// Tier 3: Liquid glass hero surface with specular highlight border.
  liquid,
}

/// Reusable surface container implementing Servio's 3-tier Glass & Solid rules.
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.tier = GlassTier.frosted,
    this.borderRadius,
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.boxShadow,
  });

  final Widget child;
  final GlassTier tier;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final List<BoxShadow>? boxShadow;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final resolvedRadius =
        borderRadius ??
        (tier == GlassTier.liquid ? AppRadius.pillAll : AppRadius.cardAll);

    if (tier == GlassTier.solid) {
      return Container(
        width: width,
        height: height,
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: colors.surfaceCard,
          borderRadius: resolvedRadius,
          border: Border.all(
            color: colors.border,
            width: AppGlass.borderWidth,
          ),
          boxShadow: boxShadow ?? AppShadows.card(isDark),
        ),
        child: child,
      );
    }

    final sigma = tier == GlassTier.liquid
        ? AppGlass.liquidBlurSigma
        : AppGlass.blurSigma;
    final fillColor = tier == GlassTier.liquid
        ? AppGlass.floatingBarFill(isDark)
        : colors.glassFill;
    final resolvedShadows =
        boxShadow ??
        (tier == GlassTier.liquid
            ? AppShadows.floatingBar(isDark)
            : AppShadows.sm(isDark));

    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: resolvedRadius,
        boxShadow: resolvedShadows,
      ),
      child: ClipRRect(
        borderRadius: resolvedRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: resolvedRadius,
              border: Border.all(
                color: colors.glassBorder,
                width: AppGlass.borderWidth,
              ),
              gradient: tier == GlassTier.liquid
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colors.glassBorder.withValues(
                          alpha: isDark ? 0.16 : 0.45,
                        ),
                        fillColor.withValues(alpha: 0.0),
                      ],
                      stops: const [0.0, 0.32],
                    )
                  : null,
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
