import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/service_model.dart';
import '../models/storefront_model.dart';

/// Opens the standardized Guest Login/Register booking gate sheet (`CUST-05`).
Future<void> showGuestBookingGateSheet(
  BuildContext context, {
  String title = 'Masuk untuk Memesan Jasa',
  required String subtitle,
}) {
  final colors = context.servioColors;
  final textTheme = context.servioText;

  return ServioBottomSheet.show<void>(
    context,
    title: title,
    subtitle: subtitle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.cardAll,
            border: Border.all(
              color: colors.primaryBright.withValues(alpha: 0.2),
            ),
          ),
          child: Text(
            'Masuk atau daftar akun pelanggan untuk melanjutkan pemesanan teknisi, pelacakan GPS, dan klaim garansi digital.',
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ServioButton.primary(
          label: 'Masuk Sekarang',
          useBrandGradient: true,
          onPressed: () {
            Navigator.of(context).pop();
            Navigator.of(context).pushNamed(RouteNames.login);
          },
        ),
        const SizedBox(height: AppSpacing.sm),
        ServioButton.outline(
          label: 'Daftar Akun Pelanggan',
          onPressed: () {
            Navigator.of(context).pop();
            Navigator.of(context).pushNamed(RouteNames.register);
          },
        ),
      ],
    ),
  );
}

/// Summary header card for [ServiceDetailScreen] with pricing, execution modes, and rating.
class ServiceSummaryCard extends StatelessWidget {
  const ServiceSummaryCard({super.key, required this.service});

  final ServiceItemModel service;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final priceRange = service.maxPrice > service.minPrice
        ? '${CurrencyFormatter.formatIdr(service.minPrice)} - ${CurrencyFormatter.formatIdr(service.maxPrice)}'
        : CurrencyFormatter.formatIdr(service.minPrice);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusBadge(
                label: service.surveyRequirement.badgeLabel,
                tone: service.surveyRequirement == SurveyRequirement.gratis
                    ? StatusBadgeTone.success
                    : StatusBadgeTone.warning,
                compact: true,
              ),
              for (final mode in service.serviceModes)
                StatusBadge(
                  label: ServiceExecutionModes.labelOf(mode),
                  tone: StatusBadgeTone.primary,
                  compact: true,
                ),
              StatusBadge(
                label: service.durationLabel,
                tone: StatusBadgeTone.neutral,
                icon: PhosphorIconsRegular.clock,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            service.title,
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Row(
            children: [
              Icon(PhosphorIconsFill.star, size: 15, color: colors.warning),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Text(
                  '${service.rating.toStringAsFixed(1)} · ${service.completedJobs} pekerjaan selesai',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.tabularStyle(
                    textTheme.caption.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            priceRange,
            style: AppTypography.tabularStyle(
              textTheme.h2.copyWith(color: colors.primaryBright),
            ),
          ),
          if (service.surveyFee > 0) ...[
            const SizedBox(height: 2),
            Text(
              'Biaya survei: ${CurrencyFormatter.formatIdr(service.surveyFee)}',
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          Text(
            service.description,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Tappable verified provider mini-card linking to `/providers/:id`.
class ServiceProviderMiniCard extends StatelessWidget {
  const ServiceProviderMiniCard({
    super.key,
    required this.provider,
    required this.onTap,
  });

  final ProviderStorefrontModel provider;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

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
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors.sky,
                    borderRadius: AppRadius.inputAll,
                  ),
                  child: Text(
                    provider.avatarInitials,
                    style: textTheme.h3.copyWith(color: colors.primaryBright),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.h3.copyWith(color: colors.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${provider.city} · ${provider.operatingHours}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  'Lihat Toko',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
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

/// Sticky bottom action bar for [ServiceDetailScreen] with Chat and Pesan Jasa Sekarang CTAs.
class ServiceStickyActionBar extends StatelessWidget {
  const ServiceStickyActionBar({
    super.key,
    required this.isCovered,
    required this.onChatTap,
    required this.onBookTap,
  });

  final bool isCovered;
  final VoidCallback onChatTap;
  final VoidCallback? onBookTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isCovered) ...[
            Text(
              'Belum tersedia di kota terpilih. Ganti kota di atas untuk memesan.',
              textAlign: TextAlign.center,
              style: textTheme.microLabel.copyWith(color: colors.warning),
            ),
            const SizedBox(height: AppSpacing.xs),
          ],
          Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                child: ServioButton.outline(
                  label: 'Chat',
                  icon: PhosphorIconsRegular.chatCircleDots,
                  isExpanded: false,
                  onPressed: onChatTap,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: ServioButton.primary(
                  label: 'Pesan Jasa Sekarang',
                  useBrandGradient: isCovered,
                  onPressed: onBookTap,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
