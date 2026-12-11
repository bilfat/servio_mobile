import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/servio_photo_preview_art.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// Origin order facts, split coverage/exclusions, and order deep link card.
class WarrantyOriginFactsCard extends StatelessWidget {
  const WarrantyOriginFactsCard({
    super.key,
    required this.warranty,
    required this.onOpenOriginOrder,
  });

  final WarrantyCardModel warranty;
  final VoidCallback onOpenOriginOrder;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final totalIdr = warranty.unitPriceIdr * warranty.quantity;
    final coverages = warranty.coverageItems.isNotEmpty
        ? warranty.coverageItems
        : <String>[warranty.termsSummary];
    final exclusions = warranty.exclusionItems.isNotEmpty
        ? warranty.exclusionItems
        : const <String>[
            'Kerusakan fisik akibat benturan atau modifikasi eksternal.',
          ];

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Sertifikat & Detail Pesanan Asal',
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${warranty.orderNumber} · ${warranty.partnerName}',
            style: textTheme.caption.copyWith(
              color: colors.primaryBright,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _FactRow(
            label: 'Masa Garansi',
            value: warranty.isActive && warranty.remainingDays > 0
                ? '${warranty.validUntilLabel} (${warranty.remainingDays} hari)'
                : warranty.validUntilLabel,
            emphasize: warranty.isActive,
          ),
          if (warranty.orderedAtLabel.isNotEmpty)
            _FactRow(label: 'Tanggal Order', value: warranty.orderedAtLabel),
          if (warranty.completedAtLabel.isNotEmpty)
            _FactRow(
              label: 'Tanggal Selesai',
              value: warranty.completedAtLabel,
            ),
          if (warranty.unitPriceIdr > 0) ...[
            _FactRow(
              label: 'Harga Satuan (${warranty.quantity}x)',
              value: CurrencyFormatter.formatIdr(warranty.unitPriceIdr),
            ),
            _FactRow(
              label: 'Total Transaksi Asal',
              value: CurrencyFormatter.formatIdr(totalIdr),
              emphasize: true,
            ),
          ],
          if (warranty.technicianName != null)
            _FactRow(label: 'Teknisi', value: warranty.technicianName!),
          if (warranty.diagnosisSummary != null)
            _FactRow(label: 'Tindakan Awal', value: warranty.diagnosisSummary!),
          const SizedBox(height: AppSpacing.sm),
          _SplitTermsTile(
            title: 'Cakupan Garansi',
            items: coverages,
            surfaceColor: colors.successSubtle,
            accentColor: colors.success,
          ),
          const SizedBox(height: AppSpacing.xs),
          _SplitTermsTile(
            title: 'Pengecualian',
            items: exclusions,
            surfaceColor: colors.errorSubtle,
            accentColor: colors.error,
          ),
          const SizedBox(height: AppSpacing.md),
          ServioButton.outline(
            label: 'Buka Pesanan Asal',
            icon: PhosphorIconsRegular.arrowSquareOut,
            onPressed: onOpenOriginOrder,
          ),
        ],
      ),
    );
  }
}

class _SplitTermsTile extends StatelessWidget {
  const _SplitTermsTile({
    required this.title,
    required this.items,
    required this.surfaceColor,
    required this.accentColor,
  });

  final String title;
  final List<String> items;
  final Color surfaceColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: accentColor.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: textTheme.microLabel.copyWith(color: accentColor),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                '• $item',
                style: textTheme.caption.copyWith(color: colors.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}

/// 3 SLA guarantee explainer cards rendered when a warranty has no claims yet.
class WarrantySlaGuaranteesCard extends StatelessWidget {
  const WarrantySlaGuaranteesCard({
    super.key,
    required this.warranty,
    this.onCreateClaim,
  });

  final WarrantyCardModel warranty;
  final VoidCallback? onCreateClaim;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    final badgeLabel = warranty.needsActivation
        ? 'Menunggu Aktivasi Garansi'
        : (!warranty.isActive
              ? 'Masa Garansi Telah Berakhir'
              : 'Garansi Aktif — Belum Ada Pengajuan');
    final badgeTone = warranty.needsActivation
        ? StatusBadgeTone.warning
        : (!warranty.isActive
              ? StatusBadgeTone.neutral
              : StatusBadgeTone.success);
    final sectionTitle = warranty.needsActivation
        ? 'Aktifkan Garansi Produk Anda'
        : (!warranty.isActive
              ? 'Periode Perlindungan Berakhir'
              : 'Perlindungan Garansi Resmi Sedang Berjalan');

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: StatusBadge(
              label: badgeLabel,
              tone: badgeTone,
              icon: PhosphorIconsFill.shieldCheck,
              compact: true,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            sectionTitle,
            style: textTheme.h3.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.md),
          const _SlaExplainerTile(
            icon: PhosphorIconsBold.clock,
            title: 'Respon Mitra Maks. 3 Hari',
            body: 'Mitra wajib memberi tanggapan resmi maksimal 3 × 24 jam kalender.',
          ),
          const SizedBox(height: AppSpacing.sm),
          const _SlaExplainerTile(
            icon: PhosphorIconsFill.shieldCheck,
            title: 'Biaya Pelanggan Rp 0',
            body: 'Pengerjaan ulang servis dan unit pengganti resmi tidak dipungut biaya.',
          ),
          const SizedBox(height: AppSpacing.sm),
          const _SlaExplainerTile(
            icon: PhosphorIconsBold.bank,
            title: 'Jaminan Dana S-Pay',
            body: 'Jika disetujui refund, dana dikembalikan penuh ke saldo S-Pay Anda.',
          ),
          if (onCreateClaim != null &&
              warranty.isActive &&
              !warranty.hasClaimHistory) ...[
            const SizedBox(height: AppSpacing.md),
            ServioButton.primary(
              label: 'Ajukan Klaim Sekarang',
              icon: PhosphorIconsBold.shieldPlus,
              onPressed: onCreateClaim,
            ),
          ],
        ],
      ),
    );
  }
}

class _SlaExplainerTile extends StatelessWidget {
  const _SlaExplainerTile({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: colors.primaryBright),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  body,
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

/// Service rework operational job tracker card (`warrantyJob`).
class ReworkJobTrackerCard extends StatelessWidget {
  const ReworkJobTrackerCard({super.key, required this.job});

  final ReworkJobTrackerModel job;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final statusLabel = switch (job.status) {
      'ACCEPTED' => 'Teknisi Menerima Tugas',
      'OTW' => 'Teknisi Menuju Lokasi',
      'IN_PROGRESS' => 'Sedang Dikerjakan',
      'DONE' => 'Pekerjaan Selesai',
      _ => 'Teknisi Ditugaskan',
    };

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  job.jobTitle,
                  style: textTheme.h3.copyWith(color: colors.textPrimary),
                ),
                StatusBadge(
                  label: statusLabel,
                  tone: job.status == 'DONE'
                      ? StatusBadgeTone.success
                      : StatusBadgeTone.info,
                  compact: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _FactRow(label: 'Teknisi Bertugas', value: job.technicianName),
          _FactRow(label: 'Kontak Teknisi', value: job.technicianPhone),
          _FactRow(label: 'Jadwal Kunjungan', value: job.schedule),
          const _FactRow(
            label: 'Biaya Jasa Garansi',
            value: 'Rp 0 (Ditanggung Garansi)',
            emphasize: true,
          ),
          if (job.completionNote != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Catatan: ${job.completionNote}',
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
          if (job.completionPhotoRef != null &&
              job.completionPhotoRef!.trim().isNotEmpty) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Bukti Penyelesaian Teknisi',
              style: textTheme.caption.copyWith(
                color: colors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            ServioPhotoPreviewArt(
              label: job.completionPhotoRef!,
              kind: ServioPhotoArtKind.after,
              badgeText: 'Bukti Selesai',
              height: 140,
            ),
          ],
        ],
      ),
    );
  }
}

/// Paid work quote approval card for non-warranty additional repairs.
class PaidWorkQuoteCard extends StatelessWidget {
  const PaidWorkQuoteCard({
    super.key,
    required this.quote,
    required this.onApprove,
  });

  final PaidWorkQuoteModel quote;
  final VoidCallback onApprove;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.warningSubtle,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                Text(
                  'Estimasi Pekerjaan Berbayar Tambahan',
                  style: textTheme.caption.copyWith(
                    color: colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  CurrencyFormatter.formatIdr(quote.amountIdr),
                  style: AppTypography.tabularStyle(
                    textTheme.h3.copyWith(color: colors.warning),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            quote.description,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (quote.customerApproved)
            const StatusBadge(
              label: 'Pekerjaan Berbayar Telah Disetujui',
              tone: StatusBadgeTone.success,
              icon: PhosphorIconsBold.checkCircle,
              compact: true,
            )
          else
            ServioButton.primary(
              label: 'Setujui Pekerjaan Berbayar',
              icon: PhosphorIconsBold.checkCircle,
              onPressed: onApprove,
            ),
        ],
      ),
    );
  }
}

class _FactRow extends StatelessWidget {
  const _FactRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: AppTypography.tabularStyle(
                textTheme.caption.copyWith(
                  color: emphasize ? colors.primaryBright : colors.textPrimary,
                  fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
