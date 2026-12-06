import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../data/mock/mock_categories_domains.dart';
import '../../../features/discovery/models/category_domain_model.dart';

/// Gojek-style 2x4 Big Category Grid (6 Big Domains + Sparepart Asli + Semua Kategori).
class BigCategoryGrid extends StatelessWidget {
  const BigCategoryGrid({
    super.key,
    required this.onDomainTap,
    required this.onProductsTap,
    required this.onAllCategoriesTap,
  });

  final ValueChanged<BigDomainModel> onDomainTap;
  final VoidCallback onProductsTap;
  final VoidCallback onAllCategoriesTap;

  static IconData _resolveDomainIcon(String iconKey) => switch (iconKey) {
        'wrench' => PhosphorIconsRegular.wrench,
        'houseLine' => PhosphorIconsRegular.houseLine,
        'broom' => PhosphorIconsRegular.broom,
        'gearSix' => PhosphorIconsRegular.calendarCheck,
        'treeEvergreen' => PhosphorIconsRegular.leaf,
        'car' => PhosphorIconsRegular.car,
        _ => PhosphorIconsRegular.squaresFour,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final domains = MockCategoriesDomains.bigDomains;

    final tiles = <_CategoryTileData>[
      for (final domain in domains)
        _CategoryTileData(
          label: domain.name,
          icon: _resolveDomainIcon(domain.iconKey),
          isAccent: false,
          onTap: () => onDomainTap(domain),
        ),
      _CategoryTileData(
        label: 'Sparepart Asli',
        icon: PhosphorIconsRegular.package,
        isAccent: true,
        onTap: onProductsTap,
      ),
      _CategoryTileData(
        label: 'Semua Kategori',
        icon: PhosphorIconsRegular.squaresFour,
        isAccent: false,
        onTap: onAllCategoriesTap,
      ),
    ];

    final topRow = tiles.take(4).toList(growable: false);
    final bottomRow = tiles.skip(4).take(4).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Kategori Layanan Utama',
                style: textTheme.h2.copyWith(color: colors.textPrimary),
              ),
            ),
            InkWell(
              onTap: onAllCategoriesTap,
              borderRadius: AppRadius.xsAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  'Lihat Semua >',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        _CategoryGridRow(items: topRow),
        const SizedBox(height: AppSpacing.md),
        _CategoryGridRow(items: bottomRow),
      ],
    );
  }
}

class _CategoryTileData {
  const _CategoryTileData({
    required this.label,
    required this.icon,
    required this.isAccent,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isAccent;
  final VoidCallback onTap;
}

class _CategoryGridRow extends StatelessWidget {
  const _CategoryGridRow({required this.items});

  final List<_CategoryTileData> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _CategoryTile(item: items[i])),
        ],
      ],
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.item});

  final _CategoryTileData item;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final boxColor = item.isAccent ? colors.ivory : colors.skyLight;
    final iconColor = item.isAccent ? colors.secondary : colors.primaryBright;
    final borderColor = item.isAccent
        ? colors.secondary.withValues(alpha: 0.24)
        : colors.primaryBright.withValues(alpha: 0.20);

    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      child: InkWell(
        onTap: item.onTap,
        borderRadius: AppRadius.cardAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: boxColor,
                  borderRadius: AppRadius.cardAll,
                  border: Border.all(color: borderColor),
                ),
                child: Icon(item.icon, size: 22, color: iconColor),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: textTheme.microLabel.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
