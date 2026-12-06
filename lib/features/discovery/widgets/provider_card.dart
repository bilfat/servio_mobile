import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/distance_calculator.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/storefront_model.dart';

/// Reusable verified provider workshop card with dual profile/booking actions (`CUST-01`, `CUST-09`).
class ProviderCard extends StatelessWidget {
  const ProviderCard({
    super.key,
    required this.provider,
    this.distanceKm,
    required this.onViewProfile,
    required this.onBook,
  });

  final ProviderStorefrontModel provider;
  final double? distanceKm;
  final VoidCallback onViewProfile;
  final VoidCallback onBook;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProviderAvatar(initials: provider.avatarInitials),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      provider.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        if (provider.isVerified)
                          const StatusBadge(
                            label: 'Mitra Terverifikasi',
                            tone: StatusBadgeTone.primary,
                            icon: PhosphorIconsFill.sealCheck,
                            compact: true,
                          ),
                        StatusBadge(
                          label: provider.isOpenNow ? 'Buka' : 'Tutup',
                          tone: provider.isOpenNow
                              ? StatusBadgeTone.success
                              : StatusBadgeTone.neutral,
                          compact: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (provider.specialties.isNotEmpty) ...[
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: provider.specialties
                  .take(3)
                  .map(
                    (specialty) => StatusBadge(
                      label: specialty,
                      tone: StatusBadgeTone.neutral,
                      compact: true,
                    ),
                  )
                  .toList(growable: false),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            children: [
              Icon(
                PhosphorIconsFill.star,
                size: 15,
                color: colors.warning,
              ),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(
                  provider.rating > 0 && provider.reviewCount > 0
                      ? '${provider.rating.toStringAsFixed(1)} (${provider.reviewCount}) · ${provider.completedJobs} selesai'
                      : 'Belum ada penilaian',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.bodySecondary.copyWith(
                      color: colors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(
                PhosphorIconsRegular.mapPin,
                size: 15,
                color: colors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  provider.city,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
              if (distanceKm != null) ...[
                const SizedBox(width: AppSpacing.sm),
                StatusBadge(
                  label: DistanceCalculator.formatDistance(distanceKm!),
                  tone: StatusBadgeTone.info,
                  compact: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _ActionButton(
                  label: 'Lihat Profil',
                  isPrimary: false,
                  onTap: onViewProfile,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: _ActionButton(
                  label: 'Pesan Jasa',
                  isPrimary: true,
                  onTap: onBook,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProviderAvatar extends StatelessWidget {
  const _ProviderAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: 48,
      height: 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.sky,
        borderRadius: AppRadius.inputAll,
        border: Border.all(
          color: colors.primaryBright.withValues(alpha: 0.25),
        ),
      ),
      child: Text(
        initials,
        style: textTheme.h3.copyWith(color: colors.primaryBright),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.isPrimary,
    required this.onTap,
  });

  final String label;
  final bool isPrimary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final bg = isPrimary ? colors.primary : colors.surfaceCard;
    final fg = isPrimary ? ServioColorTokens.onPrimary : colors.primaryBright;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.inputAll,
        child: Ink(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: AppRadius.inputAll,
            border: isPrimary ? null : Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.md,
              ),
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySecondary.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
