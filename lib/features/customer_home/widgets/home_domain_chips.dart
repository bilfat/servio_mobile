import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../discovery/controllers/discovery_catalog_controller.dart';
import '../../discovery/models/category_domain_model.dart';

/// Horizontal, scrollable domain chips replacing the old 2x4 category grid.
///
/// Each chip jumps straight into a filtered catalog, so the home screen stays
/// short and the browsing happens where the results are.
class HomeDomainChips extends StatelessWidget {
  const HomeDomainChips({
    super.key,
    required this.onDomainTap,
    required this.onProductsTap,
    required this.onAllCategoriesTap,
    this.catalogController,
  });

  final ValueChanged<BigDomainModel> onDomainTap;
  final VoidCallback onProductsTap;
  final VoidCallback onAllCategoriesTap;
  final DiscoveryCatalogController? catalogController;

  static IconData _iconFor(String iconKey) => switch (iconKey) {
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
    final domains = catalogController?.bigDomains ?? ServioBigDomains.all;

    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.zero,
        children: [
          for (final domain in domains) ...[
            _DomainChip(
              label: domain.name,
              icon: _iconFor(domain.iconKey),
              onTap: () => onDomainTap(domain),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
          _DomainChip(
            label: 'Sparepart',
            icon: PhosphorIconsRegular.package,
            onTap: onProductsTap,
          ),
          const SizedBox(width: AppSpacing.xs),
          _DomainChip(
            label: 'Semua',
            icon: PhosphorIconsRegular.squaresFour,
            onTap: onAllCategoriesTap,
            muted: true,
          ),
          const SizedBox(width: AppSpacing.lg),
        ],
      ),
    );
  }
}

class _DomainChip extends StatelessWidget {
  const _DomainChip({
    required this.label,
    required this.icon,
    required this.onTap,
    this.muted = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final isDark = context.isDarkMode;
    final accent = isDark ? colors.primaryBright : colors.primary;
    final fg = muted ? colors.textSecondary : colors.textPrimary;

    return Material(
      color: muted ? colors.surfaceSoft : colors.surfaceCard,
      borderRadius: AppRadius.pillAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: colors.border),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: muted ? colors.textMuted : accent),
                const SizedBox(width: 6),
                Text(
                  label,
                  maxLines: 1,
                  style: context.servioText.caption.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
