import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Guest preview gate shown on `Tanya AI` when the user has not authenticated (`CUST-10`).
class AiGuestGateCard extends StatelessWidget {
  const AiGuestGateCard({
    super.key,
    required this.onLoginTap,
    required this.onRegisterTap,
    required this.onBackToHomeTap,
    required this.onExploreCatalogTap,
  });

  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;
  final VoidCallback onBackToHomeTap;
  final VoidCallback onExploreCatalogTap;

  static const _benefits = <(IconData, String, String)>[
    (
      PhosphorIconsFill.camera,
      'Analisa Foto, Video & Audio',
      'Kirim hingga 8 lampiran kerusakan per giliran chat untuk diagnosa lebih presisi.',
    ),
    (
      PhosphorIconsFill.shieldWarning,
      'Cek Urgensi & Keselamatan K3',
      'Deteksi dini potensi bahaya listrik atau kebocoran air beserta langkah aman awal.',
    ),
    (
      PhosphorIconsFill.wrench,
      'Rekomendasi Teknisi & Sparepart',
      'Estimasi biaya transparan dan 1-tap ke layanan serta suku cadang terverifikasi.',
    ),
  ];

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
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: const [
              StatusBadge(
                label: 'Tanya AI Multimodal',
                icon: PhosphorIconsFill.sparkle,
                tone: StatusBadgeTone.secondary,
              ),
              StatusBadge(
                label: 'Khusus Pelanggan Masuk',
                icon: PhosphorIconsFill.lockKey,
                tone: StatusBadgeTone.primary,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Diagnosa Kerusakan Cerdas Sebelum Panggil Teknisi',
            style: textTheme.h1.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Masuk atau daftar sebagai Pelanggan untuk berkonsultasi dengan AI Servio menggunakan teks, foto kerusakan, klip video, dan rekaman suara.',
            style: textTheme.bodySecondary.copyWith(
              color: colors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (final item in _benefits) ...[
            _BenefitRow(
              icon: item.$1,
              title: item.$2,
              subtitle: item.$3,
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const SizedBox(height: AppSpacing.md),
          ServioButton.primary(
            label: 'Masuk / Daftar Sekarang',
            icon: PhosphorIconsRegular.signIn,
            useBrandGradient: true,
            onPressed: onLoginTap,
          ),
          const SizedBox(height: AppSpacing.sm),
          ServioButton.outline(
            label: 'Daftar Pelanggan Gratis',
            icon: PhosphorIconsRegular.userPlus,
            onPressed: onRegisterTap,
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            alignment: WrapAlignment.center,
            children: [
              TextButton.icon(
                onPressed: onBackToHomeTap,
                icon: const Icon(PhosphorIconsRegular.house, size: 18),
                label: const Text('Kembali ke Beranda'),
              ),
              TextButton.icon(
                onPressed: onExploreCatalogTap,
                icon: const Icon(PhosphorIconsRegular.compass, size: 18),
                label: const Text('Jelajahi Katalog'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSubtle,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: colors.skyLight,
              borderRadius: AppRadius.xsAll,
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: colors.primaryBright),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  subtitle,
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
