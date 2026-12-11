import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/indonesia_regions_mock.dart';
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
import 'service_city_coverage_box.dart';
import 'service_sop_warranty_card.dart';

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

/// TikTok Shop / Shopee price + title + trust anchor header card for [ServiceDetailScreen] (`CUST-05`).
class ServiceSummaryCard extends StatelessWidget {
  const ServiceSummaryCard({
    super.key,
    required this.service,
    this.onReviewsTap,
  });

  final ServiceItemModel service;
  final VoidCallback? onReviewsTap;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  priceRange,
                  style: AppTypography.tabularStyle(
                    textTheme.h1.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const StatusBadge(
                label: 'Escrow S-Pay',
                tone: StatusBadgeTone.success,
                icon: PhosphorIconsFill.shieldCheck,
                compact: true,
              ),
            ],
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
            service.title,
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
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
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: InkWell(
              onTap: onReviewsTap,
              borderRadius: AppRadius.xsAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Icon(
                      PhosphorIconsFill.star,
                      size: 15,
                      color: colors.warning,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        service.rating > 0
                            ? '${service.rating.toStringAsFixed(1)} · ${service.completedJobs} pekerjaan selesai'
                            : 'Layanan baru · Terverifikasi mitra',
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
                    if (onReviewsTap != null)
                      Icon(
                        PhosphorIconsBold.caretRight,
                        size: 13,
                        color: colors.textMuted,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Unified 1px-divided service info card combining City Coverage Selector & Service Warranty row.
class ServiceUnifiedInfoCard extends StatelessWidget {
  const ServiceUnifiedInfoCard({
    super.key,
    required this.service,
    required this.selectedCityCode,
    required this.onCityChanged,
    this.onApplyToActiveLocation,
    this.isCoveredOverride,
  });

  final ServiceItemModel service;
  final String selectedCityCode;
  final ValueChanged<OfficialCity> onCityChanged;
  final ValueChanged<OfficialCity>? onApplyToActiveLocation;
  final bool? isCoveredOverride;

  void _openWarrantySheet(BuildContext context) {
    ServioBottomSheet.show<void>(
      context,
      title: 'Detail Garansi Layanan',
      subtitle: service.title,
      child: ServiceWarrantyDetailContent(service: service),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ServiceCityCoverageBox(
            service: service,
            selectedCityCode: selectedCityCode,
            onCityChanged: onCityChanged,
            onApplyToActiveLocation: onApplyToActiveLocation,
            embeddedInUnifiedCard: true,
            isCoveredOverride: isCoveredOverride,
          ),
          if (service.hasWarranty) ...[
            Divider(height: 1, thickness: 1, color: colors.border),
            Material(
              type: MaterialType.transparency,
              child: InkWell(
                key: const ValueKey('service_detail_warranty_row'),
                onTap: () => _openWarrantySheet(context),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(AppRadius.card),
                ),
                child: Padding(
                  padding: AppSpacing.cardPadding,
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: colors.successSubtle,
                          borderRadius: AppRadius.inputAll,
                        ),
                        child: Icon(
                          PhosphorIconsFill.shieldCheck,
                          size: 18,
                          color: colors.success,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              service.warrantyName,
                              style: textTheme.bodySecondary.copyWith(
                                color: colors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              service.warrantyCoverage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.caption.copyWith(
                                color: colors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Icon(
                        PhosphorIconsBold.caretRight,
                        size: 16,
                        color: colors.textMuted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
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
                      const SizedBox(height: 2),
                      Text(
                        '★ ${provider.rating.toStringAsFixed(1)} (${provider.reviewCount} ulasan) · ${provider.completedJobs} selesai',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.tabularStyle(
                          textTheme.microLabel.copyWith(
                            color: colors.primaryBright,
                            fontWeight: FontWeight.w600,
                          ),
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

/// TikTok Shop / Shopee sticky bottom action bar for [ServiceDetailScreen] (`Toko`, `Chat`, `Pesan Jasa Sekarang`).
class ServiceStickyActionBar extends StatelessWidget {
  const ServiceStickyActionBar({
    super.key,
    required this.isCovered,
    required this.onChatTap,
    required this.onBookTap,
    this.onStoreTap,
  });

  final bool isCovered;
  final VoidCallback onChatTap;
  final VoidCallback? onBookTap;
  final VoidCallback? onStoreTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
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
              if (onStoreTap != null)
                _ServiceBarIconAction(
                  key: const ValueKey('service_detail_store_btn'),
                  icon: PhosphorIconsRegular.storefront,
                  label: 'Toko',
                  onTap: onStoreTap!,
                ),
              if (onStoreTap != null) const SizedBox(width: 4),
              _ServiceBarIconAction(
                key: const ValueKey('service_detail_chat_btn'),
                icon: PhosphorIconsRegular.chatCircleDots,
                label: 'Chat',
                onTap: onChatTap,
              ),
              const SizedBox(width: AppSpacing.sm),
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

class _ServiceBarIconAction extends StatelessWidget {
  const _ServiceBarIconAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Tooltip(
      message: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.inputAll,
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.inputAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 19, color: colors.textPrimary),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.microLabel.copyWith(
                      color: colors.textSecondary,
                      fontWeight: FontWeight.w600,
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
