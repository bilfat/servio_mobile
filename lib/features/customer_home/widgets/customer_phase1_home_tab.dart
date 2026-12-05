import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/state/app_session_controller.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Phase 1 Beranda preview combining Gojek 2x4 Big Categories and Shopee feed preview.
class CustomerPhase1HomeTab extends StatelessWidget {
  const CustomerPhase1HomeTab({
    super.key,
    required this.session,
    required this.onOpenLogin,
    required this.onOpenAiTab,
  });

  final AppSessionController session;
  final VoidCallback onOpenLogin;
  final VoidCallback onOpenAiTab;

  static const _categories = <(String, IconData)>[
    ('Repair & Teknis', PhosphorIconsRegular.wrench),
    ('Rumah & Bangunan', PhosphorIconsRegular.houseLine),
    ('Cleaning & Sanitasi', PhosphorIconsRegular.broom),
    ('Maintenance', PhosphorIconsRegular.calendarCheck),
    ('Lingkungan & Hama', PhosphorIconsRegular.leaf),
    ('Otomotif', PhosphorIconsRegular.car),
    ('Sparepart Asli', PhosphorIconsRegular.package),
    ('Semua Kategori', PhosphorIconsRegular.squaresFour),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final user = session.currentUser;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.bottomNavClearance(context),
      ),
      children: [
        if (session.isGuest)
          GlassContainer(
            tier: GlassTier.solid,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const StatusBadge(
                  label: 'Mode Tamu · Eksplorasi Katalog',
                  icon: PhosphorIconsRegular.compass,
                  tone: StatusBadgeTone.primary,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  AppConstants.brandTagline,
                  style: context.servioText.h3.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Dilindungi Escrow S-Pay & Garansi Resmi 30–90 Hari.',
                  style: context.servioText.bodySecondary.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  label: 'Masuk / Daftar Pelanggan',
                  useBrandGradient: true,
                  onPressed: onOpenLogin,
                ),
              ],
            ),
          )
        else
          GlassContainer(
            tier: GlassTier.solid,
            padding: AppSpacing.cardPadding,
            child: Row(
              children: [
                Image.asset(
                  'assets/images/logo_spay.png',
                  width: 32,
                  height: 32,
                  fit: BoxFit.contain,
                  semanticLabel: 'Logo S-Pay',
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'S-Pay Refund',
                        style: context.servioText.caption.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      Text(
                        CurrencyFormatter.formatIdr(125000),
                        style: AppTypography.tabularStyle(
                          context.servioText.h3.copyWith(
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                StatusBadge(
                  label: 'Tier ${user?.loyaltyTier ?? 'Bronze'}',
                  icon: PhosphorIconsFill.crown,
                  tone: StatusBadgeTone.warning,
                ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Kategori Layanan Utama',
          style: context.servioText.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.md),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _categories.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.78,
          ),
          itemBuilder: (context, index) {
            final item = _categories[index];
            return InkWell(
              onTap: () => FloatingToast.show(
                context,
                message: 'Kategori "${item.$1}" hadir lengkap di Phase 2.',
                type: ToastType.info,
              ),
              borderRadius: AppRadius.cardAll,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.skyLight,
                      borderRadius: AppRadius.cardAll,
                      border: Border.all(
                        color: colors.primaryBright.withValues(alpha: 0.2),
                      ),
                    ),
                    child: Icon(item.$2, size: 22, color: colors.primaryBright),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    item.$1,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: context.servioText.microLabel.copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        GlassContainer(
          tier: GlassTier.solid,
          padding: AppSpacing.cardPadding,
          child: Row(
            children: [
              Icon(
                PhosphorIconsFill.sparkle,
                size: 28,
                color: colors.secondary,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bingung rusaknya apa?',
                      style: context.servioText.h3.copyWith(
                        color: colors.textPrimary,
                      ),
                    ),
                    Text(
                      'Coba Diagnosa AI dengan keluhan teks, foto, atau video.',
                      style: context.servioText.caption.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              ServioButton.outline(
                label: 'Tanya AI',
                isExpanded: false,
                onPressed: onOpenAiTab,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Rekomendasi Jasa & Sparepart (Preview)',
          style: context.servioText.h2.copyWith(color: colors.textPrimary),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(
              child: _CatalogPreviewCard(
                title: 'Cuci AC Split 0.5–2 PK',
                price: CurrencyFormatter.formatIdr(85000),
                badge: 'Garansi 30 Hari',
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: _CatalogPreviewCard(
                title: 'Kapasitor AC Original',
                price: CurrencyFormatter.formatIdr(65000),
                badge: 'Sparepart Asli',
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CatalogPreviewCard extends StatelessWidget {
  const _CatalogPreviewCard({
    required this.title,
    required this.price,
    required this.badge,
  });

  final String title;
  final String price;
  final String badge;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return GlassContainer(
      tier: GlassTier.solid,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          StatusBadge(label: badge, tone: StatusBadgeTone.success, compact: true),
          const SizedBox(height: AppSpacing.sm),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.servioText.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            price,
            style: AppTypography.tabularStyle(
              context.servioText.bodyPrimary.copyWith(
                color: colors.primaryBright,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
