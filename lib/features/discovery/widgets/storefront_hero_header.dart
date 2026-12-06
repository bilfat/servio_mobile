import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../models/storefront_model.dart';

export 'storefront_sheets.dart';

/// Dark-themed hero banner shared by [ProviderStorefrontScreen] & [MerchantStorefrontScreen] (`CUST-08`).
class StorefrontHeroHeader extends StatelessWidget {
  const StorefrontHeroHeader._({
    super.key,
    required this.name,
    required this.avatarInitials,
    required this.city,
    required this.address,
    required this.operatingHours,
    required this.isOpenNow,
    required this.isVerified,
    required this.verifiedBadgeLabel,
    required this.rating,
    required this.reviewCount,
    required this.volumeLabel,
    required this.distanceKm,
    required this.radiusLabel,
    required this.description,
    required this.highlights,
    required this.onRatingTap,
    required this.onShareTap,
    required this.onContactTap,
  });

  /// Constructs a dark hero header for a verified service provider workshop.
  factory StorefrontHeroHeader.provider({
    Key? key,
    required ProviderStorefrontModel provider,
    required double distanceKm,
    required VoidCallback onRatingTap,
    required VoidCallback onShareTap,
    required VoidCallback onContactTap,
  }) {
    return StorefrontHeroHeader._(
      key: key,
      name: provider.name,
      avatarInitials: provider.avatarInitials,
      city: provider.city,
      address: provider.address,
      operatingHours: provider.operatingHours,
      isOpenNow: provider.isOpenNow,
      isVerified: provider.isVerified,
      verifiedBadgeLabel: 'Mitra Terverifikasi',
      rating: provider.rating,
      reviewCount: provider.reviewCount,
      volumeLabel: '${provider.completedJobs} selesai',
      distanceKm: distanceKm,
      radiusLabel: 'Radius ${provider.workRadiusKm.round()} km',
      description: provider.description,
      highlights: provider.specialties,
      onRatingTap: onRatingTap,
      onShareTap: onShareTap,
      onContactTap: onContactTap,
    );
  }

  /// Constructs a dark hero header for a verified sparepart/equipment merchant.
  factory StorefrontHeroHeader.merchant({
    Key? key,
    required MerchantStorefrontModel merchant,
    required double distanceKm,
    required VoidCallback onRatingTap,
    required VoidCallback onShareTap,
    required VoidCallback onContactTap,
  }) {
    final maxPlatformRadius = AppConstants.maxCoverageRadiusKm.round();
    final deliveryRadius = merchant.maxDeliveryRadiusKm.round();
    return StorefrontHeroHeader._(
      key: key,
      name: merchant.name,
      avatarInitials: merchant.avatarInitials,
      city: merchant.city,
      address: merchant.address,
      operatingHours: merchant.operatingHours,
      isOpenNow: merchant.isOpenNow,
      isVerified: merchant.isVerified,
      verifiedBadgeLabel: 'Suku Cadang 100% Asli',
      rating: merchant.rating,
      reviewCount: merchant.reviewCount,
      volumeLabel: '${merchant.soldCount} terjual',
      distanceKm: distanceKm,
      radiusLabel: 'Kirim $deliveryRadius km (Maks $maxPlatformRadius km)',
      description: merchant.description,
      highlights: merchant.brandSpecialties,
      onRatingTap: onRatingTap,
      onShareTap: onShareTap,
      onContactTap: onContactTap,
    );
  }

  final String name;
  final String avatarInitials;
  final String city;
  final String address;
  final String operatingHours;
  final bool isOpenNow;
  final bool isVerified;
  final String verifiedBadgeLabel;
  final double rating;
  final int reviewCount;
  final String volumeLabel;
  final double distanceKm;
  final String radiusLabel;
  final String description;
  final List<String> highlights;
  final VoidCallback onRatingTap;
  final VoidCallback onShareTap;
  final VoidCallback onContactTap;

  @override
  Widget build(BuildContext context) {
    const dark = ServioColorTokens.dark;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.heroPadding,
      decoration: BoxDecoration(
        borderRadius: AppRadius.heroAll,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [dark.surfaceCard, dark.surfaceElevated],
        ),
        border: Border.all(color: dark.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              if (isVerified)
                _DarkHeroPill(
                  label: verifiedBadgeLabel,
                  icon: PhosphorIconsFill.sealCheck,
                  tint: dark.primaryBright,
                  bg: dark.sky,
                ),
              _DarkHeroPill(
                label: 'Escrow Servio',
                icon: PhosphorIconsFill.shieldCheck,
                tint: dark.success,
                bg: dark.successSubtle,
              ),
              _DarkHeroPill(
                label: isOpenNow ? 'Buka' : 'Tutup',
                tint: isOpenNow ? dark.success : dark.textSecondary,
                bg: isOpenNow ? dark.successSubtle : dark.surfaceSoft,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: ServioColorTokens.brandGradient,
                  borderRadius: AppRadius.cardAll,
                ),
                child: Text(
                  avatarInitials,
                  style: textTheme.h2.copyWith(
                    color: ServioColorTokens.onPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: textTheme.h2.copyWith(color: dark.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      address,
                      style: textTheme.caption.copyWith(
                        color: dark.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '$city · $operatingHours',
                      style: AppTypography.tabularStyle(
                        textTheme.caption.copyWith(color: dark.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            description,
            style: textTheme.bodySecondary.copyWith(color: dark.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              _DarkHeroPill(
                label: DistanceCalculator.formatDistance(distanceKm),
                icon: PhosphorIconsRegular.mapPin,
                tint: dark.primaryBright,
                bg: dark.sky,
              ),
              _DarkHeroPill(
                label: radiusLabel,
                icon: PhosphorIconsRegular.compass,
                tint: dark.textPrimary,
                bg: dark.surfaceSoft,
              ),
            ],
          ),
          if (highlights.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final item in highlights)
                  _DarkHeroPill(
                    label: item,
                    tint: dark.textSecondary,
                    bg: dark.surfaceSoft,
                  ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          InkWell(
            onTap: onRatingTap,
            borderRadius: AppRadius.inputAll,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: dark.surfaceSoft,
                borderRadius: AppRadius.inputAll,
                border: Border.all(color: dark.border),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIconsFill.star,
                    size: 16,
                    color: dark.warning,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      '${rating.toStringAsFixed(1)} ($reviewCount ulasan) · $volumeLabel',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabularStyle(
                        textTheme.bodySecondary.copyWith(
                          color: dark.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Text(
                    'Lihat Ulasan →',
                    style: textTheme.caption.copyWith(
                      color: dark.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _DarkHeroActionButton(
                  label: 'Bagikan Toko',
                  icon: PhosphorIconsRegular.shareNetwork,
                  onTap: onShareTap,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _DarkHeroActionButton(
                  label: 'Hubungi Toko',
                  icon: PhosphorIconsRegular.chatCircleDots,
                  isPrimary: true,
                  onTap: onContactTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DarkHeroPill extends StatelessWidget {
  const _DarkHeroPill({
    required this.label,
    required this.tint,
    required this.bg,
    this.icon,
  });

  final String label;
  final Color tint;
  final Color bg;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = context.servioText;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: AppRadius.pillAll,
        border: Border.all(color: tint.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: tint),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.tabularStyle(
                textTheme.microLabel.copyWith(color: tint),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DarkHeroActionButton extends StatelessWidget {
  const _DarkHeroActionButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    const dark = ServioColorTokens.dark;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: isPrimary ? dark.primary : dark.surfaceSoft,
            borderRadius: AppRadius.inputAll,
            border: Border.all(
              color: isPrimary ? dark.primaryBright : dark.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    icon,
                    size: 16,
                    color: isPrimary
                        ? ServioColorTokens.onPrimary
                        : dark.textPrimary,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.caption.copyWith(
                        color: isPrimary
                            ? ServioColorTokens.onPrimary
                            : dark.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
