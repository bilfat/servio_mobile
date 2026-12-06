import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/storefront_model.dart';

/// Banner shown on [ProductsCatalogScreen] when filtering products for a single merchant (`CUST-06`).
class SelectedMerchantBanner extends StatelessWidget {
  const SelectedMerchantBanner({
    super.key,
    required this.merchant,
    required this.distanceKm,
    required this.onClear,
    required this.onOpenStorefront,
  });

  final MerchantStorefrontModel merchant;
  final double distanceKm;
  final VoidCallback onClear;
  final VoidCallback onOpenStorefront;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.sky,
                  borderRadius: AppRadius.inputAll,
                ),
                child: Text(
                  merchant.avatarInitials,
                  style: textTheme.h3.copyWith(color: colors.primaryBright),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      merchant.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    Text(
                      '${merchant.city} · ${DistanceCalculator.formatDistance(distanceKm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(color: colors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('clear_merchant_filter'),
                onPressed: onClear,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                tooltip: 'Lihat Semua Toko',
                icon: Icon(
                  PhosphorIconsRegular.x,
                  size: 18,
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: InkWell(
              onTap: onOpenStorefront,
              borderRadius: AppRadius.xsAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Text(
                  'Kunjungi Etalase Toko →',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact merchant card rendered in the horizontal matched-merchants strip (`CUST-06`).
class MatchedMerchantStripCard extends StatelessWidget {
  const MatchedMerchantStripCard({
    super.key,
    required this.merchant,
    required this.distanceKm,
    required this.onTap,
  });

  final MerchantStorefrontModel merchant;
  final double distanceKm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return SizedBox(
      width: 220,
      child: GlassContainer(
        tier: GlassTier.solid,
        borderRadius: AppRadius.cardAll,
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.cardAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.cardAll,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.sky,
                          borderRadius: AppRadius.inputAll,
                        ),
                        child: Text(
                          merchant.avatarInitials,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          merchant.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Wrap(
                    spacing: AppSpacing.xs,
                    runSpacing: AppSpacing.xs,
                    children: [
                      StatusBadge(
                        label: DistanceCalculator.formatDistance(distanceKm),
                        tone: StatusBadgeTone.info,
                        compact: true,
                      ),
                      StatusBadge(
                        label: '${merchant.rating.toStringAsFixed(1)}★',
                        tone: StatusBadgeTone.warning,
                        compact: true,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
