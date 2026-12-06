import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';

/// Customer footer trust, KBLI 2026 compliance, and legal policy card (`CUST-27`).
class CustomerFooterTrustCard extends StatelessWidget {
  const CustomerFooterTrustCard({super.key});

  static const List<({IconData icon, String title, String subtitle})>
  _trustItems = [
    (
      icon: PhosphorIconsFill.shieldCheck,
      title: 'Escrow Dana Aman',
      subtitle:
          'Dana tertahan aman di rekening penampung sampai pekerjaan tuntas & disetujui.',
    ),
    (
      icon: PhosphorIconsFill.clock,
      title: 'Garansi 30–90 Hari',
      subtitle:
          'Jaminan purna jual transparan dengan klaim digital langsung dari aplikasi.',
    ),
    (
      icon: PhosphorIconsFill.sealCheck,
      title: 'Teknisi & Toko Terverifikasi',
      subtitle:
          'Verifikasi identitas KYC resmi, sertifikasi teknis, dan kepatuhan SOP.',
    ),
    (
      icon: PhosphorIconsFill.scales,
      title: 'Mediasi Sengketa Adil',
      subtitle:
          'Tim mediator netral 24/7 siap menengahi komplain & perlindungan escrow.',
    ),
  ];

  void _openPolicySheet(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<String> points,
  }) {
    ServioBottomSheet.show<void>(
      context,
      title: title,
      subtitle: subtitle,
      stickyFooter: ServioButton.primary(
        label: 'Tutup',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: _LegalPolicySheetBody(points: points),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.skyLight,
                  borderRadius: AppRadius.inputAll,
                  border: Border.all(color: colors.border),
                ),
                alignment: Alignment.center,
                child: Icon(
                  PhosphorIconsFill.shieldStar,
                  size: 20,
                  color: colors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jaminan Kepercayaan SERVIO',
                      style: textTheme.h3.copyWith(color: colors.textPrimary),
                    ),
                    Text(
                      'More Than Service, A Better Everyday',
                      style: textTheme.microLabel.copyWith(
                        color: colors.secondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < _trustItems.length; i++) ...[
            _TrustHighlightRow(
              icon: _trustItems[i].icon,
              title: _trustItems[i].title,
              subtitle: _trustItems[i].subtitle,
            ),
            if (i < _trustItems.length - 1)
              const SizedBox(height: AppSpacing.sm),
          ],
          Divider(height: AppSpacing.xl, color: colors.border),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  PhosphorIconsBold.lockKey,
                  size: 15,
                  color: colors.primaryBright,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'Terdaftar resmi PT Servio Teknologi Indonesia · KBLI 2026\nHotline Resmi: 1500-789 · support@servio.id',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              _PolicyLinkChip(
                label: 'Syarat & Ketentuan',
                onTap: () => _openPolicySheet(
                  context,
                  title: 'Syarat & Ketentuan',
                  subtitle: 'PT Servio Teknologi Indonesia · KBLI 2026',
                  points: const [
                    'Seluruh transaksi jasa dan suku cadang dilindungi sistem Escrow Servio hingga pelanggan menyetujui hasil pekerjaan atau masa konfirmasi 48–72 jam selesai.',
                    'Biaya survei akan dipotong langsung dari total tagihan pengerjaan apabila pelanggan menyetujui diagnosa dan kuotasi mitra.',
                    'Setiap pesanan berhak mendapatkan 1 kali pengajuan klaim garansi digital sesuai masa perlindungan 30–90 hari pada sertifikat transaksi.',
                  ],
                ),
              ),
              _PolicyLinkChip(
                label: 'Kebijakan Privasi',
                onTap: () => _openPolicySheet(
                  context,
                  title: 'Kebijakan Privasi Data',
                  subtitle: 'Perlindungan data identitas, KYC & alamat pelanggan',
                  points: const [
                    'Data identitas, nomor telepon, dan alamat pelanggan hanya digunakan untuk verifikasi akun, pengiriman suku cadang, serta penugasan teknisi resmi.',
                    'NIK 16 digit disimpan secara terenkripsi untuk mencegah penyalahgunaan promo dan klaim garansi ganda.',
                    'Pelanggan dapat mengelola sesi perangkat aktif kapan saja melalui menu Keamanan & Sesi Perangkat.',
                  ],
                ),
              ),
              _PolicyLinkChip(
                label: 'Kebijakan Pengembalian',
                onTap: () => _openPolicySheet(
                  context,
                  title: 'Kebijakan Pengembalian & Refund',
                  subtitle: 'Retur produk fisik & pengembalian dana S-Pay',
                  points: const [
                    'Pengajuan retur produk dapat dilakukan maksimal 7 hari sejak paket diterima (status Delivered/Completed) melalui halaman Cek Kelayakan Retur.',
                    'Untuk kendala barang rusak saat diterima atau item kurang, lampirkan kemasan asli dan video unboxing agar inspeksi QC berjalan cepat (maks 1x24 jam).',
                    'Dana pengembalian yang disetujui otomatis dikreditkan ke Dompet Refund S-Pay untuk dipakai ulang atau dicairkan ke rekening bank.',
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrustHighlightRow extends StatelessWidget {
  const _TrustHighlightRow({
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

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.xsAll,
            border: Border.all(color: colors.border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 17, color: colors.primaryBright),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                subtitle,
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PolicyLinkChip extends StatelessWidget {
  const _PolicyLinkChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.pillAll,
            border: Border.all(color: colors.border),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Text(
                label,
                style: textTheme.caption.copyWith(
                  color: colors.primaryBright,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalPolicySheetBody extends StatelessWidget {
  const _LegalPolicySheetBody({required this.points});

  final List<String> points;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < points.length; i++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  PhosphorIconsFill.checkCircle,
                  size: 16,
                  color: colors.success,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  points[i],
                  style: textTheme.bodySecondary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          if (i < points.length - 1) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }
}
