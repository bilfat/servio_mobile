import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';

/// Summary modal bottom sheet for Servio Terms of Service & Privacy Policy.
class TermsPrivacySheet {
  const TermsPrivacySheet._();

  static Future<void> show(BuildContext context) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Syarat & Kebijakan Privasi',
      subtitle: 'Perlindungan akun, dana Escrow S-Pay, dan garansi SERVIO',
      stickyFooter: Builder(
        builder: (sheetContext) => ServioButton.primary(
          label: 'Saya Mengerti',
          onPressed: () => Navigator.of(sheetContext).pop(),
        ),
      ),
      child: const _TermsPrivacyContent(),
    );
  }
}

class _TermsPrivacyContent extends StatelessWidget {
  const _TermsPrivacyContent();

  @override
  Widget build(BuildContext context) {
    final items = <(IconData, String, String)>[
      (
        PhosphorIconsRegular.shieldCheck,
        'Perlindungan Dana Escrow S-Pay',
        'Pembayaran ditahan di rekening Escrow aman dan hanya diteruskan ke mitra setelah pengerjaan selesai serta dikonfirmasi Pelanggan.',
      ),
      (
        PhosphorIconsRegular.wrench,
        'Transparansi Diagnosa & Sparepart',
        'Teknisi wajib mengajukan rincian biaya setelah cek fisik untuk disetujui Pelanggan sebelum pengerjaan dilanjutkan.',
      ),
      (
        PhosphorIconsRegular.sealCheck,
        'Garansi Resmi 30–90 Hari',
        'Layanan yang memenuhi syarat dilindungi garansi perbaikan ulang gratis dan mediasi netral 24/7.',
      ),
      (
        PhosphorIconsRegular.lockKey,
        'Privasi & Keamanan Data',
        'Data kontak, alamat, dan verifikasi NIK hanya digunakan untuk operasional layanan dan tidak dibagikan ke pihak tidak berkepentingan.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 0; i < items.length; i++) ...[
          _PolicyRow(
            icon: items[i].$1,
            title: items[i].$2,
            description: items[i].$3,
          ),
          if (i < items.length - 1) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}

class _PolicyRow extends StatelessWidget {
  const _PolicyRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: colors.primaryBright),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: context.servioText.bodyPrimary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                description,
                style: context.servioText.bodySecondary.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
