import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/status_badge.dart';

/// Compact summary strip displayed at the top of embedded Jasa & Belanja catalogs.
class CatalogSummaryStrip extends StatelessWidget {
  const CatalogSummaryStrip({
    super.key,
    required this.domainId,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.badgeLabel,
    this.badgeTone = StatusBadgeTone.primary,
  });

  final String domainId;
  final IconData icon;
  final String title;
  final String subtitle;
  final String badgeLabel;
  final StatusBadgeTone badgeTone;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = ServioDomainPalette.resolve(colors, domainId);

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: palette.background,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: palette.border),
            ),
            child: Icon(icon, size: 20, color: palette.foreground),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.microLabel.copyWith(color: colors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          StatusBadge(
            label: badgeLabel,
            tone: badgeTone,
            compact: true,
          ),
        ],
      ),
    );
  }
}
