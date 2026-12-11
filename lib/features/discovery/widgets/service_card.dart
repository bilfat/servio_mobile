import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';
import 'catalog_card_parts.dart';
import 'catalog_hero_visual.dart';

/// Catalog card for a verified Servio service listing (`CUST-01`, `CUST-04`).
///
/// Reading order is deliberate so a shopper can scan a grid quickly:
/// image → provider identity → title → rating → survey chip → price.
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
    final hasRange = service.maxPrice > service.minPrice;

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
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                CatalogHeroVisual(
                  domainId: service.domainId,
                  iconKey: service.imageIconKey,
                  fallbackIconKey: 'wrench',
                  outerPadding: AppSpacing.sm,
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
                CatalogCardTitle(text: service.title),
                const SizedBox(height: 6),
                CatalogCardIdentity(
                  name: service.providerName,
                  icon: PhosphorIconsFill.storefront,
                  onTap: onProviderTap,
                  trailingText: service.providerCity,
                ),
                const SizedBox(height: 4),
                CatalogCardRating(
                  rating: service.rating,
                  reviewCount: service.completedJobs,
                  emptyLabel: 'Baru',
                  suffixIcon: PhosphorIconsRegular.clock,
                  suffixText: service.durationLabel,
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(
                    label: service.surveyRequirement.badgeLabel,
                    tone: _surveyTone(),
                    compact: true,
                  ),
                ),
                const CatalogCardDivider(),
                CatalogCardPriceFooter(
                  priceCaption: hasRange ? 'Mulai dari' : 'Harga tetap',
                  priceLabel: CurrencyFormatter.formatIdr(service.minPrice),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
