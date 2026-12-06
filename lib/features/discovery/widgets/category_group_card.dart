import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/category_domain_model.dart';
import 'catalog_hero_visual.dart';
import 'discovery_filter_pill.dart';

/// Category directory card with icon, optional badge, description, & subcategory pills (`CUST-03`).
class CategoryGroupCard extends StatelessWidget {
  const CategoryGroupCard({
    super.key,
    required this.category,
    required this.onTap,
    required this.onSubcategoryTap,
  });

  final ServiceCategoryModel category;
  final VoidCallback onTap;
  final ValueChanged<ServiceSubcategoryModel> onSubcategoryTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final palette = CatalogHeroVisual.resolvePalette(colors, category.domainId);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.cardAll,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadius.cardAll,
          child: Padding(
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [palette.start, palette.end],
                        ),
                        borderRadius: AppRadius.inputAll,
                        border: Border.all(
                          color: palette.accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Icon(
                        CatalogHeroVisual.resolveIcon(category.iconKey),
                        size: 24,
                        color: palette.accent,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (category.badgeLabel != null) ...[
                            StatusBadge(
                              label: category.badgeLabel!,
                              tone: StatusBadgeTone.secondary,
                              compact: true,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                          ],
                          Text(
                            category.name,
                            style: textTheme.h3.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            category.description,
                            style: textTheme.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (category.subcategories.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      for (final sub in category.subcategories)
                        DiscoveryFilterPill(
                          label: sub.name,
                          selected: false,
                          onTap: () => onSubcategoryTap(sub),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Buka Kategori',
                      style: textTheme.caption.copyWith(
                        color: colors.primaryBright,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Icon(
                      PhosphorIconsRegular.arrowRight,
                      size: 14,
                      color: colors.primaryBright,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
