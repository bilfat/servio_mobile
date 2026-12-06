import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/router/route_names.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/layouts/focused_page_scaffold.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';

/// Four-step Servio Customer Protection SOP screen (`/how-it-works`, `CUST-27`).
class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  static const _steps = [
    (
      '1. Pilih Jasa atau Sparepart Resmi',
      'Pesan layanan teknisi bersertifikat atau belanja suku cadang asli dengan harga dan estimasi jarak transparan.',
      PhosphorIconsFill.magnifyingGlass,
    ),
    (
      '2. Diagnosa Jelas Sebelum Pengerjaan',
      'Untuk perbaikan jasa, teknisi wajib mengirim temuan dan rincian biaya agar Anda setujui sebelum tindakan fisik dilakukan.',
      PhosphorIconsFill.clipboardText,
    ),
    (
      '3. Perlindungan Dana Escrow & Bukti Before-After',
      'Pembayaran Anda ditahan aman di Escrow Servio hingga dokumentasi hasil kerja atau pengiriman diterima.',
      PhosphorIconsFill.shieldCheck,
    ),
    (
      '4. Garansi Resmi & Dompet Refund S-Pay',
      'Nikmati perlindungan garansi perbaikan ulang, retur barang, hingga pengembalian dana transparan ke S-Pay.',
      PhosphorIconsFill.wallet,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return FocusedPageScaffold(
      title: 'Cara Kerja & Perlindungan SERVIO',
      subtitle: 'Standar layanan & perlindungan konsumen 4 langkah',
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxl,
        ),
        children: [
          for (final step in _steps) ...[
            GlassContainer(
              tier: GlassTier.solid,
              borderRadius: AppRadius.cardAll,
              padding: AppSpacing.cardPadding,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: colors.skyLight,
                      borderRadius: AppRadius.inputAll,
                    ),
                    alignment: Alignment.center,
                    child: Icon(step.$3, color: colors.primaryBright, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          step.$1,
                          style: textTheme.h3.copyWith(color: colors.textPrimary),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          step.$2,
                          style: textTheme.bodySecondary.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          GlassContainer(
            tier: GlassTier.solid,
            borderRadius: AppRadius.cardAll,
            padding: AppSpacing.cardPadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Jaminan Layanan SERVIO',
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    StatusBadge(
                      label: 'Garansi Pengerjaan 14-60 Hari',
                      tone: StatusBadgeTone.success,
                      compact: true,
                    ),
                    StatusBadge(
                      label: 'Escrow Terproteksi 72 Jam',
                      tone: StatusBadgeTone.info,
                      compact: true,
                    ),
                    StatusBadge(
                      label: 'Suku Cadang Terverifikasi',
                      tone: StatusBadgeTone.primary,
                      compact: true,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                ServioButton.primary(
                  key: const ValueKey('how_it_works_explore_btn'),
                  label: 'Mulai Cari Teknisi',
                  icon: PhosphorIconsBold.wrench,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(RouteNames.services),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
