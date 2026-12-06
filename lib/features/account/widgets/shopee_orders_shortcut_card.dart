import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_count_badge.dart';
import '../../../shared/widgets/status_badge.dart';

/// Shopee-style `Pesanan Saya` shortcut block with 5 semantic icon wells (`CUST-27`).
class ShopeeOrdersShortcutCard extends StatelessWidget {
  const ShopeeOrdersShortcutCard({
    super.key,
    required this.unpaidCount,
    required this.processingCount,
    required this.activeDeliveryCount,
    required this.reviewCount,
    required this.warrantyCount,
    required this.onViewAll,
    required this.onWarrantyTap,
  });

  final int unpaidCount;
  final int processingCount;
  final int activeDeliveryCount;
  final int reviewCount;
  final int warrantyCount;
  final VoidCallback onViewAll;
  final VoidCallback onWarrantyTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final shortcuts = [
      (
        icon: PhosphorIconsRegular.wallet,
        label: 'Belum Bayar',
        count: unpaidCount,
        tone: StatusBadgeTone.warning,
        onTap: onViewAll,
      ),
      (
        icon: PhosphorIconsRegular.package,
        label: 'Diproses',
        count: processingCount,
        tone: StatusBadgeTone.primary,
        onTap: onViewAll,
      ),
      (
        icon: PhosphorIconsRegular.truck,
        label: 'Berlangsung',
        count: activeDeliveryCount,
        tone: StatusBadgeTone.info,
        onTap: onViewAll,
      ),
      (
        icon: PhosphorIconsRegular.star,
        label: 'Beri Nilai',
        count: reviewCount,
        tone: StatusBadgeTone.success,
        onTap: onViewAll,
      ),
      (
        icon: PhosphorIconsRegular.shieldCheck,
        label: 'Garansi & Retur',
        count: warrantyCount,
        tone: StatusBadgeTone.secondary,
        onTap: onWarrantyTap,
      ),
    ];

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Pesanan Saya',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                TextButton.icon(
                  onPressed: onViewAll,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(PhosphorIconsRegular.caretRight, size: 16),
                  label: const Text('Lihat Semua'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - (AppSpacing.xs * 4)) / 3;
              return Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.sm,
                children: [
                  for (final entry in shortcuts)
                    SizedBox(
                      width: constraints.maxWidth < 330 ? itemWidth : null,
                      child: _OrderShortcutWellTile(
                        icon: entry.icon,
                        label: entry.label,
                        count: entry.count,
                        toneColors: StatusBadge.resolveToneColors(
                          colors,
                          entry.tone,
                        ),
                        onTap: entry.onTap,
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OrderShortcutWellTile extends StatelessWidget {
  const _OrderShortcutWellTile({
    required this.icon,
    required this.label,
    required this.count,
    required this.toneColors,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int count;
  final ({Color foreground, Color background}) toneColors;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 56,
          minHeight: 56,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xs,
            vertical: AppSpacing.xs,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: toneColors.background,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: toneColors.foreground.withValues(alpha: 0.24),
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      icon,
                      size: 20,
                      color: toneColors.foreground,
                    ),
                  ),
                  if (count > 0)
                    Positioned(
                      right: -6,
                      top: -4,
                      child: ServioCountBadge(count: count),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.microLabel.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
