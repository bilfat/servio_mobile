import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/category_domain_model.dart';

/// Resolves icon, semantic accent palette, and visual hero container for catalog cards.
class CatalogHeroVisual extends StatelessWidget {
  const CatalogHeroVisual({
    super.key,
    required this.domainId,
    required this.iconKey,
    this.fallbackIconKey,
    this.topStartBadge,
    this.topEndBadge,
    this.minHeight = 90,
    this.outerPadding = AppSpacing.sm,
  });

  final String domainId;
  final String iconKey;
  final String? fallbackIconKey;
  final Widget? topStartBadge;
  final Widget? topEndBadge;
  final double minHeight;
  final double outerPadding;

  /// Returns whether [value] points to a remote `http://` or `https://` image URL.
  static bool isImageUrl(String value) {
    final lower = value.trim().toLowerCase();
    return lower.startsWith('http://') || lower.startsWith('https://');
  }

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
    final domain = ServioBigDomains.findById(domainId);
    if (domain != null) return domain.shortLabel;
    final key = domainId.trim().toLowerCase();
    if (key == 'sparepart' ||
        key == 'spareparts' ||
        key == 'products' ||
        key == 'product' ||
        key == 'produk' ||
        key == 'barang') {
      return 'Sparepart';
    }
    return 'Layanan';
  }

  /// Resolves domain-appropriate background, accent, and border colors via [ServioDomainPalette].
  static ({Color start, Color end, Color accent, Color border}) resolvePalette(
    ServioColorTokens colors,
    String domainId,
  ) {
    final resolved = ServioDomainPalette.resolve(colors, domainId);
    return (
      start: resolved.background,
      end: Color.lerp(resolved.background, colors.surfaceCard, 0.35)!,
      accent: resolved.foreground,
      border: resolved.border,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final palette = resolvePalette(colors, domainId);
    final innerRadius = AppRadius.concentricAll(AppRadius.card, outerPadding);

    Widget buildFallbackCard() {
      final iconLookup = isImageUrl(iconKey)
          ? (fallbackIconKey ?? 'package')
          : iconKey;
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
            color: palette.border,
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: colors.surfaceCard.withValues(alpha: 0.85),
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(
                    color: palette.accent.withValues(alpha: 0.2),
                  ),
                ),
                child: Icon(
                  resolveIcon(iconLookup),
                  size: 21,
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

    Widget buildImageFallbackBackdrop() {
      final iconLookup = isImageUrl(iconKey)
          ? (fallbackIconKey ?? 'package')
          : iconKey;
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [palette.start, palette.end],
          ),
        ),
        child: Center(
          child: Container(
            key: const ValueKey('catalog_hero_icon_box'),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.surfaceCard.withValues(alpha: 0.85),
              borderRadius: AppRadius.inputAll,
              border: Border.all(
                color: palette.accent.withValues(alpha: 0.2),
              ),
            ),
            child: Icon(
              resolveIcon(iconLookup),
              size: 21,
              color: palette.accent,
            ),
          ),
        ),
      );
    }

    if (!isImageUrl(iconKey)) {
      return buildFallbackCard();
    }

    return Container(
      width: double.infinity,
      height: minHeight + 36,
      decoration: BoxDecoration(
        borderRadius: innerRadius,
        color: palette.start,
        border: Border.all(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            iconKey.trim(),
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                color: palette.start,
                alignment: Alignment.center,
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: palette.accent,
                  ),
                ),
              );
            },
            errorBuilder: (_, _, _) => buildImageFallbackBackdrop(),
          ),
          // Scrim top & bottom edges only so floating badges remain crisp over photos.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.36),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.34),
                ],
                stops: const [0.0, 0.38, 0.62, 1.0],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.xs + 2),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (topStartBadge != null || topEndBadge != null)
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (topStartBadge != null) topStartBadge!,
                      if (topEndBadge != null) topEndBadge!,
                    ],
                  )
                else
                  const SizedBox.shrink(),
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
          ),
        ],
      ),
    );
  }
}
