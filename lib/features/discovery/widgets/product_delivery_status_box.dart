import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/location_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../location/widgets/location_picker_sheet.dart';
import '../models/product_model.dart';
import '../services/discovery_review_mappers.dart';

/// Live distance & delivery eligibility card for [ProductDetailScreen] (`CUST-07`).
class ProductDeliveryStatusBox extends StatelessWidget {
  const ProductDeliveryStatusBox({
    super.key,
    required this.product,
    required this.locationController,
    this.isCustomer = false,
    this.embeddedInUnifiedCard = false,
    this.deliveryCheck,
  });

  final ProductItemModel product;
  final LocationController locationController;
  final bool isCustomer;
  final bool embeddedInUnifiedCard;
  final DeliveryCheckResult? deliveryCheck;

  /// Effective delivery radius clamped by platform [AppConstants.maxCoverageRadiusKm].
  static double effectiveRadiusKm(ProductItemModel product) =>
      math.min(product.maxDeliveryRadiusKm, AppConstants.maxCoverageRadiusKm);

  /// Computes distance in km between [locationController.activeLocation] and [product].
  static double distanceKmFor(
    ProductItemModel product,
    LocationController locationController,
  ) {
    final active = locationController.activeLocation;
    return DistanceCalculator.calculateKm(
      active.latitude,
      active.longitude,
      product.latitude,
      product.longitude,
    );
  }

  /// Returns `true` when [product] can be delivered to active customer location.
  static bool isEligible(
    ProductItemModel product,
    LocationController locationController,
  ) {
    return distanceKmFor(product, locationController) <=
        effectiveRadiusKm(product);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return AnimatedBuilder(
      animation: locationController,
      builder: (context, _) {
        final active = locationController.activeLocation;
        final remote = deliveryCheck;
        final distanceKm =
            remote?.distanceKm ?? distanceKmFor(product, locationController);
        final maxRadius =
            remote?.maximumDistanceKm ?? effectiveRadiusKm(product);
        final eligible = remote?.isDeliverable ?? (distanceKm <= maxRadius);
        final maxRadiusLabel = maxRadius.round();

        final body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  PhosphorIconsRegular.truck,
                  size: 18,
                  color: colors.primaryBright,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Pengiriman & Lokasi',
                    style: textTheme.h3.copyWith(color: colors.textPrimary),
                  ),
                ),
                StatusBadge(
                  label: DistanceCalculator.formatDistance(distanceKm),
                  tone: eligible
                      ? StatusBadgeTone.info
                      : StatusBadgeTone.error,
                  compact: true,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: eligible ? colors.successSubtle : colors.errorSubtle,
                borderRadius: AppRadius.inputAll,
                border: Border.all(
                  color: (eligible ? colors.success : colors.error)
                      .withValues(alpha: 0.35),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    eligible
                        ? PhosphorIconsFill.checkCircle
                        : PhosphorIconsFill.warningCircle,
                    size: 18,
                    color: eligible ? colors.success : colors.error,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eligible
                              ? 'Tersedia untuk pengiriman'
                              : 'Di luar jangkauan pengiriman (> $maxRadiusLabel km)',
                          style: AppTypography.tabularStyle(
                            textTheme.bodySecondary.copyWith(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          eligible
                              ? 'Dikirim dari ${product.merchantCity} ke ${active.label} (maks $maxRadiusLabel km).'
                              : (remote?.reason != null &&
                                        remote!.reason!.trim().isNotEmpty
                                    ? remote.reason!
                                    : 'Jarak toko ${DistanceCalculator.formatDistance(distanceKm)} dari ${active.label} melebihi batas pengiriman $maxRadiusLabel km.'),
                          style: AppTypography.tabularStyle(
                            textTheme.caption.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: ServioButton.outline(
                label: 'Ubah Lokasi Pengiriman',
                icon: PhosphorIconsRegular.mapPin,
                isExpanded: !embeddedInUnifiedCard,
                onPressed: () => LocationPickerSheet.show(
                  context,
                  locationController: locationController,
                  isCustomer: isCustomer,
                ),
              ),
            ),
          ],
        );

        if (embeddedInUnifiedCard) {
          return Padding(
            padding: AppSpacing.cardPadding,
            child: body,
          );
        }

        return GlassContainer(
          tier: GlassTier.solid,
          borderRadius: AppRadius.cardAll,
          padding: AppSpacing.cardPadding,
          child: body,
        );
      },
    );
  }
}
