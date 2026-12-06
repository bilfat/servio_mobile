import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Guest prompt card shown in `OrdersHubTab` when the user has not logged in (`CUST-12`).
class OrdersGuestGateCard extends StatelessWidget {
  const OrdersGuestGateCard({
    super.key,
    required this.onLoginTap,
    required this.onRegisterTap,
  });

  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.heroAll,
      padding: AppSpacing.heroPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              StatusBadge(
                label: 'Mode Tamu',
                icon: PhosphorIconsFill.lockKey,
                tone: StatusBadgeTone.primary,
              ),
              StatusBadge(
                label: 'Order Jasa & Barang',
                icon: PhosphorIconsFill.receipt,
                tone: StatusBadgeTone.info,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Pantau Order Jasa & Sparepart di Satu Tempat',
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Masuk atau daftar sebagai Pelanggan untuk melacak teknisi secara live, menyetujui diagnosa, membayar tagihan, dan memberi ulasan.',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          ServioButton.primary(
            label: 'Masuk / Daftar Pelanggan',
            icon: PhosphorIconsRegular.signIn,
            useBrandGradient: true,
            onPressed: onLoginTap,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Daftar Akun Baru',
            icon: PhosphorIconsRegular.userPlus,
            onPressed: onRegisterTap,
          ),
        ],
      ),
    );
  }
}
