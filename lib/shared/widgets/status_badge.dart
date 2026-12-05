import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_typography.dart';

/// Semantic color tone for [StatusBadge] and [CountdownTimerPill].
enum StatusBadgeTone {
  neutral,
  primary,
  secondary,
  success,
  warning,
  error,
  info,
}

/// Compact pill badge displaying semantic status text and optional leading icon.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    this.tone = StatusBadgeTone.neutral,
    this.icon,
    this.compact = false,
  });

  final String label;
  final StatusBadgeTone tone;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final palette = resolveToneColors(colors, tone);

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.sm : AppSpacing.md,
        vertical: compact ? AppSpacing.xs : AppSpacing.xs + 2,
      ),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: AppRadius.pillAll,
        border: Border.all(
          color: palette.foreground.withValues(alpha: 0.22),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: compact ? 12 : 14,
              color: palette.foreground,
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.servioText.microLabel.copyWith(
                color: palette.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Resolves foreground and subtle background tokens for a semantic [tone].
  static ({Color foreground, Color background}) resolveToneColors(
    ServioColorTokens colors,
    StatusBadgeTone tone,
  ) {
    return switch (tone) {
      StatusBadgeTone.neutral => (
        foreground: colors.textSecondary,
        background: colors.surfaceSoft,
      ),
      StatusBadgeTone.primary => (
        foreground: colors.primaryBright,
        background: colors.skyLight,
      ),
      StatusBadgeTone.secondary => (
        foreground: colors.secondary,
        background: colors.secondary.withValues(alpha: 0.12),
      ),
      StatusBadgeTone.success => (
        foreground: colors.success,
        background: colors.successSubtle,
      ),
      StatusBadgeTone.warning => (
        foreground: colors.warning,
        background: colors.warningSubtle,
      ),
      StatusBadgeTone.error => (
        foreground: colors.error,
        background: colors.errorSubtle,
      ),
      StatusBadgeTone.info => (
        foreground: colors.info,
        background: colors.infoSubtle,
      ),
    };
  }
}
