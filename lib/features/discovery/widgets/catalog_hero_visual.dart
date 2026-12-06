import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../shared/widgets/status_badge.dart';

/// Resolves icon, semantic accent palette, and visual hero container for catalog cards.
class CatalogHeroVisual extends StatelessWidget {
  const CatalogHeroVisual({
    super.key,
    required this.domainId,
    required this.iconKey,
    this.topStartBadge,
    this.topEndBadge,
    this.minHeight = 104,
    this.outerPadding = AppSpacing.md,
  });

  final String domainId;
  final String iconKey;
  final Widget? topStartBadge;
  final Widget? topEndBadge;
  final double minHeight;
  final double outerPadding;

  /// Resolves a Phosphor icon from a catalog `imageIconKey` string.
  static IconData resolveIcon(String key) => switch (key) {
        'fan' => PhosphorIconsDuotone.fan,
        'thermometerCold' => PhosphorIconsDuotone.thermometerCold,
        'snowflake' => PhosphorIconsDuotone.snowflake,
        'washingMachine' => PhosphorIconsDuotone.washingMachine,
        'lightning' => PhosphorIconsDuotone.lightning,
        'plug' => PhosphorIconsDuotone.plug,
        'drop' => PhosphorIconsDuotone.drop,
        'pipe' => PhosphorIconsDuotone.pipe,
        'paintRoller' => PhosphorIconsDuotone.paintRoller,
        'houseLine' => PhosphorIconsDuotone.houseLine,
        'broom' => PhosphorIconsDuotone.broom,
        'sparkle' => PhosphorIconsDuotone.sparkle,
        'armchair' => PhosphorIconsDuotone.armchair,
        'gearSix' => PhosphorIconsDuotone.gearSix,
        'treeEvergreen' => PhosphorIconsDuotone.treeEvergreen,
        'bug' => PhosphorIconsDuotone.bug,
        'shieldCheck' => PhosphorIconsDuotone.shieldCheck,
        'car' => PhosphorIconsDuotone.car,
        'wrench' => PhosphorIconsDuotone.wrench,
        'cpu' => PhosphorIconsDuotone.cpu,
        _ => PhosphorIconsDuotone.package,
      };

  /// Resolves short Indonesian domain label from [domainId].
  static String domainLabel(String domainId) {
    return MockCategoriesDomains.findDomainById(domainId)?.shortLabel ??
        'Layanan';
  }

  /// Resolves domain-appropriate background and accent colors from [ServioColorTokens].
  static ({Color start, Color end, Color accent}) resolvePalette(
    ServioColorTokens colors,
    String domainId,
  ) {
    return switch (domainId) {
      'cleaning' => (
          start: colors.successSubtle,
          end: colors.skyLight,
          accent: colors.success,
        ),
      'home' => (
          start: colors.ivory,
          end: colors.skyLight,
          accent: colors.warning,
        ),
      'environment' => (
          start: colors.successSubtle,
          end: colors.ivoryLight,
          accent: colors.success,
        ),
      'automotive' => (
          start: colors.infoSubtle,
          end: colors.skyLight,
          accent: colors.info,
        ),
      'maintenance' => (
          start: colors.skyLight,
          end: colors.ivory,
          accent: colors.primaryBright,
        ),
      _ => (
          start: colors.sky,
          end: colors.skyLight,
          accent: colors.primaryBright,
        ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final palette = resolvePalette(colors, domainId);
    final innerRadius = AppRadius.concentricAll(AppRadius.card, outerPadding);

    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        borderRadius: innerRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [palette.start, palette.end],
        ),
        border: Border.all(
          color: palette.accent.withValues(alpha: 0.18),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (topStartBadge != null || topEndBadge != null) ...[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (topStartBadge != null) topStartBadge!,
                if (topEndBadge != null) topEndBadge!,
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          Center(
            child: Container(
              key: const ValueKey('catalog_hero_icon_box'),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.surfaceCard.withValues(alpha: 0.85),
                borderRadius: AppRadius.inputAll,
                border: Border.all(
                  color: palette.accent.withValues(alpha: 0.2),
                ),
              ),
              child: Icon(
                resolveIcon(iconKey),
                size: 24,
                color: palette.accent,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: StatusBadge(
              label: domainLabel(domainId),
              tone: StatusBadgeTone.primary,
              compact: true,
            ),
          ),
        ],
      ),
    );
  }
}
