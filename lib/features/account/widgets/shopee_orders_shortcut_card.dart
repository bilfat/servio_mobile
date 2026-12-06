import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_count_badge.dart';

/// Shopee-style `Pesanan Saya` shortcut block with 5 status counters (`CUST-27`).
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
      (PhosphorIconsRegular.wallet, 'Belum Bayar', unpaidCount, onViewAll),
      (PhosphorIconsRegular.package, 'Diproses', processingCount, onViewAll),
      (
        PhosphorIconsRegular.truck,
        'Berlangsung',
        activeDeliveryCount,
        onViewAll,
      ),
      (PhosphorIconsRegular.star, 'Beri Nilai', reviewCount, onViewAll),
      (
        PhosphorIconsRegular.shieldCheck,
        'Garansi & Retur',
        warrantyCount,
        onWarrantyTap,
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
                      child: InkWell(
                        onTap: entry.$4,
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
                                    Icon(
                                      entry.$1,
                                      size: 24,
                                      color: colors.primaryBright,
                                    ),
                                    if (entry.$3 > 0)
                                      Positioned(
                                        right: -10,
                                        top: -6,
                                        child: ServioCountBadge(count: entry.$3),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: AppSpacing.xs),
                                Text(
                                  entry.$2,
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
