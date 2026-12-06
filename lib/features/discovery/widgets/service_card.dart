import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';
import 'catalog_hero_visual.dart';

/// Reusable catalog card for a verified Servio service listing (`CUST-01`, `CUST-04`).
class ServiceCard extends StatelessWidget {
  const ServiceCard({
    super.key,
    required this.service,
    this.distanceKm,
    required this.onTap,
    this.onProviderTap,
  });

  final ServiceItemModel service;
  final double? distanceKm;
  final VoidCallback onTap;
  final VoidCallback? onProviderTap;

  StatusBadgeTone _surveyTone() => switch (service.surveyRequirement) {
        SurveyRequirement.gratis => StatusBadgeTone.success,
        SurveyRequirement.required => StatusBadgeTone.warning,
        SurveyRequirement.optional => StatusBadgeTone.info,
      };

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final priceLabel = service.maxPrice > service.minPrice
        ? 'Mulai ${CurrencyFormatter.formatIdr(service.minPrice)}'
        : CurrencyFormatter.formatIdr(service.minPrice);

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
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                CatalogHeroVisual(
                  domainId: service.domainId,
                  iconKey: service.imageIconKey,
                  topStartBadge: service.hasWarranty
                      ? StatusBadge(
                          label: 'Garansi ${service.warrantyDays} Hr',
                          tone: StatusBadgeTone.success,
                          icon: PhosphorIconsFill.shieldCheck,
                          compact: true,
                        )
                      : null,
                  topEndBadge: distanceKm != null
                      ? StatusBadge(
                          label: DistanceCalculator.formatDistance(distanceKm!),
                          tone: StatusBadgeTone.neutral,
                          icon: PhosphorIconsRegular.mapPin,
                          compact: true,
                        )
                      : null,
                ),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    const StatusBadge(
                      label: 'Layanan Jasa',
                      tone: StatusBadgeTone.info,
                      icon: PhosphorIconsRegular.wrench,
                      compact: true,
                    ),
                    StatusBadge(
                      label: service.surveyRequirement.badgeLabel,
                      tone: _surveyTone(),
                      compact: true,
                    ),
                    const StatusBadge(
                      label: 'Resmi',
                      tone: StatusBadgeTone.primary,
                      icon: PhosphorIconsFill.sealCheck,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  service.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.xs),
                _ProviderLocationRow(
                  providerName: service.providerName,
                  providerCity: service.providerCity,
                  onTap: onProviderTap,
                ),
                const SizedBox(height: AppSpacing.xs),
                _ServiceRatingRow(
                  rating: service.rating,
                  completedJobs: service.completedJobs,
                  durationLabel: service.durationLabel,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  priceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.bodyPrimary.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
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

class _ProviderLocationRow extends StatelessWidget {
  const _ProviderLocationRow({
    required this.providerName,
    required this.providerCity,
    this.onTap,
  });

  final String providerName;
  final String providerCity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final row = Row(
      children: [
        Icon(
          PhosphorIconsFill.sealCheck,
          size: 14,
          color: colors.primaryBright,
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: Text(
            '$providerName · $providerCity',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );

    if (onTap == null) return row;
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.xsAll,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: row,
      ),
    );
  }
}

class _ServiceRatingRow extends StatelessWidget {
  const _ServiceRatingRow({
    required this.rating,
    required this.completedJobs,
    required this.durationLabel,
  });

  final double rating;
  final int completedJobs;
  final String durationLabel;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Row(
      children: [
        Icon(
          PhosphorIconsFill.star,
          size: 14,
          color: colors.warning,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            rating > 0
                ? '${rating.toStringAsFixed(1)} ($completedJobs)'
                : 'Belum ada penilaian',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.tabularStyle(
              textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Icon(
          PhosphorIconsRegular.clock,
          size: 13,
          color: colors.textMuted,
        ),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            durationLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.caption.copyWith(color: colors.textSecondary),
          ),
        ),
      ],
    );
  }
}
