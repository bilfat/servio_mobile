import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Guest Super-Home welcome card highlighting Escrow S-Pay, warranty protection, and quick CTAs.
class GuestHomeHeroCard extends StatelessWidget {
  const GuestHomeHeroCard({
    super.key,
    required this.onLoginTap,
    required this.onRegisterTap,
    required this.onExploreCatalogTap,
    required this.onTryAiTap,
    this.onPopularQueryTap,
    this.onActivateGpsTap,
  });

  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;
  final VoidCallback onExploreCatalogTap;
  final VoidCallback onTryAiTap;
  final ValueChanged<String>? onPopularQueryTap;
  final VoidCallback? onActivateGpsTap;

  static const List<String> _popularQueries = [
    'Servis AC',
    'Pipa Bocor',
    'Cuci Sofa',
    'Oli & Aki',
  ];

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
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const StatusBadge(
                label: 'Mode Tamu · Eksplorasi Katalog',
                icon: PhosphorIconsRegular.compass,
                tone: StatusBadgeTone.primary,
              ),
              InkWell(
                onTap: onRegisterTap,
                borderRadius: AppRadius.pillAll,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  child: Text(
                    'Daftar Akun >',
                    style: textTheme.caption.copyWith(
                      color: colors.primaryBright,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppConstants.brandTagline,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Dilindungi Escrow S-Pay & Garansi Resmi 30–90 Hari untuk servis rumah dan otomotif.',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Masuk / Daftar',
            useBrandGradient: true,
            onPressed: onLoginTap,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ServioButton.outline(
                label: 'Jelajahi Katalog',
                icon: PhosphorIconsRegular.squaresFour,
                isExpanded: false,
                onPressed: onExploreCatalogTap,
              ),
              ServioButton.outline(
                label: 'Coba Tanya AI',
                icon: PhosphorIconsRegular.sparkle,
                isExpanded: false,
                onPressed: onTryAiTap,
              ),
              if (onActivateGpsTap != null)
                ServioButton.outline(
                  key: const ValueKey('guest_activate_gps_btn'),
                  label: 'Aktifkan GPS',
                  icon: PhosphorIconsRegular.crosshair,
                  isExpanded: false,
                  onPressed: onActivateGpsTap,
                ),
            ],
          ),
          if (onPopularQueryTap != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pencarian Populer',
              style: textTheme.caption.copyWith(
                color: colors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Material(
              type: MaterialType.transparency,
              child: Wrap(
                spacing: AppSpacing.xs,
                runSpacing: AppSpacing.xs,
                children: _popularQueries
                    .map(
                      (q) => ActionChip(
                        key: ValueKey('guest_popular_pill_$q'),
                        avatar: Icon(
                          PhosphorIconsRegular.magnifyingGlass,
                          size: 14,
                          color: colors.primaryBright,
                        ),
                        label: Text(q),
                        onPressed: () => onPopularQueryTap!(q),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
