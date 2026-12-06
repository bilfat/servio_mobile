import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_count_badge.dart';

/// 2-column `Pesanan Saya` shortcut block (`Pesanan Barang` | `Pesanan Jasa`) with live badges.
class ShopeeOrdersShortcutCard extends StatelessWidget {
  const ShopeeOrdersShortcutCard({
    super.key,
    this.unpaidCount = 0,
    this.processingCount = 0,
    this.activeDeliveryCount = 0,
    this.reviewCount = 0,
    this.warrantyCount = 0,
    this.productOrderCount,
    this.serviceOrderCount,
    required this.onViewAll,
    this.onProductOrdersTap,
    this.onServiceOrdersTap,
    this.onWarrantyTap,
  });

  final int unpaidCount;
  final int processingCount;
  final int activeDeliveryCount;
  final int reviewCount;
  final int warrantyCount;
  final int? productOrderCount;
  final int? serviceOrderCount;
  final VoidCallback onViewAll;
  final VoidCallback? onProductOrdersTap;
  final VoidCallback? onServiceOrdersTap;
  final VoidCallback? onWarrantyTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final resolvedProductCount =
        productOrderCount ?? (processingCount + activeDeliveryCount);
    final resolvedServiceCount =
        serviceOrderCount ?? (unpaidCount + reviewCount);

    final productPalette = ServioDomainPalette.resolve(colors, 'maintenance');
    final servicePalette = ServioDomainPalette.resolve(colors, 'ac');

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
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _OrderDomainGridCard(
                    cardKey: const Key('profile_orders_product_card'),
                    icon: PhosphorIconsFill.package,
                    title: 'Pesanan Barang',
                    subtitle: resolvedProductCount > 0
                        ? '$resolvedProductCount pesanan aktif'
                        : 'Sparepart & produk',
                    count: resolvedProductCount,
                    palette: productPalette,
                    onTap: onProductOrdersTap ?? onViewAll,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: _OrderDomainGridCard(
                    cardKey: const Key('profile_orders_service_card'),
                    icon: PhosphorIconsFill.wrench,
                    title: 'Pesanan Jasa',
                    subtitle: resolvedServiceCount > 0
                        ? '$resolvedServiceCount pesanan aktif'
                        : 'Booking & teknisi',
                    count: resolvedServiceCount,
                    palette: servicePalette,
                    onTap: onServiceOrdersTap ?? onViewAll,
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

class _OrderDomainGridCard extends StatelessWidget {
  const _OrderDomainGridCard({
    required this.cardKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.palette,
    required this.onTap,
  });

  final Key cardKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final int count;
  final ({Color background, Color foreground, Color border}) palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: cardKey,
        onTap: onTap,
        borderRadius: AppRadius.inputAll,
        child: Container(
          constraints: const BoxConstraints(minHeight: 88),
          decoration: BoxDecoration(
            color: palette.background.withValues(alpha: 0.45),
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: palette.border),
          ),
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: colors.surfaceCard,
                      borderRadius: AppRadius.inputAll,
                      border: Border.all(color: palette.border),
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 20, color: palette.foreground),
                  ),
                  if (count > 0) ServioCountBadge(count: count),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
