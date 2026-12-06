import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// Interactive adaptive horizontal timeline (`CUST-24`).
/// Builds adaptive branch steps when [claimCase] is provided and opens
/// a detail popover sheet when tapping any step node.
class ClaimProgressTimeline extends StatefulWidget {
  const ClaimProgressTimeline({
    super.key,
    this.steps = const <ClaimTimelineStep>[],
    this.claimCase,
  });

  final List<ClaimTimelineStep> steps;
  final WarrantyClaimCaseModel? claimCase;

  @override
  State<ClaimProgressTimeline> createState() => _ClaimProgressTimelineState();
}

class _ClaimProgressTimelineState extends State<ClaimProgressTimeline> {
  int _selectedIndex = 0;

  List<ClaimTimelineStep> get _effectiveSteps {
    final c = widget.claimCase;
    if (c == null) return widget.steps;
    return _buildAdaptiveSteps(c);
  }

  @override
  void initState() {
    super.initState();
    final steps = _effectiveSteps;
    final activeIdx = steps.indexWhere((s) => s.isCurrent);
    _selectedIndex = activeIdx >= 0 ? activeIdx : 0;
  }

  void _openStepPopover(ClaimTimelineStep step, int number) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final statusLabel = step.isCompleted
        ? 'Selesai'
        : (step.isCurrent ? 'Sedang Berjalan' : 'Menunggu');
    final tone = step.isCompleted
        ? StatusBadgeTone.success
        : (step.isCurrent ? StatusBadgeTone.primary : StatusBadgeTone.neutral);

    ServioBottomSheet.show<void>(
      context,
      title: 'Tahap $number: ${step.title}',
      subtitle: '${step.actorLabel} · ${step.timestampLabel}',
      stickyFooter: ServioButton.primary(
        label: 'Tutup Detail Tahap',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            children: [
              StatusBadge(label: statusLabel, tone: tone, compact: true),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Diproses Oleh: ${step.actorLabel}',
                  style: textTheme.caption.copyWith(
                    color: colors.primaryBright,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Waktu: ${step.timestampLabel}',
                  style: textTheme.caption.copyWith(color: colors.textMuted),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  step.note,
                  style: textTheme.bodyPrimary.copyWith(
                    color: colors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final steps = _effectiveSteps;
    if (steps.isEmpty) return const SizedBox.shrink();
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final clampedIndex = _selectedIndex.clamp(0, steps.length - 1);
    final selected = steps[clampedIndex];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                _TimelineStepPill(
                  index: i + 1,
                  step: steps[i],
                  isSelected: i == clampedIndex,
                  onTap: () {
                    setState(() => _selectedIndex = i);
                    _openStepPopover(steps[i], i + 1);
                  },
                ),
                if (i < steps.length - 1)
                  Container(
                    width: 20,
                    height: 2,
                    color: steps[i].isCompleted ? colors.success : colors.border,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.sky.withValues(alpha: 0.4)),
          ),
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
                      selected.title,
                      style: textTheme.bodyPrimary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      selected.timestampLabel,
                      style: textTheme.microLabel.copyWith(
                        color: colors.primaryBright,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Aktor: ${selected.actorLabel}',
                style: textTheme.caption.copyWith(
                  color: colors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                selected.note,
                style: textTheme.bodySecondary.copyWith(
                  color: colors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<ClaimTimelineStep> _buildAdaptiveSteps(WarrantyClaimCaseModel c) {
    final isCompleted = c.status == AfterSalesMainStatus.completed;
    final isRejected = c.status == AfterSalesMainStatus.rejected;
    final isNoResponseOnly =
        c.isSlaOverdue && c.status == AfterSalesMainStatus.submitted;

    if (isRejected) {
      return [
        ClaimTimelineStep(
          title: 'Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Tercatat',
          note: 'Klaim diajukan dengan alasan: ${c.selectedReason}',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Ditinjau',
          actorLabel: c.partnerName,
          timestampLabel: 'Selesai ditinjau',
          note: 'Mitra meninjau kelengkapan data & bukti kendala.',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Ditolak',
          actorLabel: c.partnerName,
          timestampLabel: 'Keputusan final',
          note:
              c.rejectionReason ??
              'Klaim tidak memenuhi kriteria garansi resmi.',
          isCompleted: false,
          isCurrent: true,
        ),
      ];
    }

    if (isNoResponseOnly) {
      return [
        ClaimTimelineStep(
          title: 'Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Tercatat',
          note: 'Klaim diajukan dengan alasan: ${c.selectedReason}',
          isCompleted: true,
        ),
        const ClaimTimelineStep(
          title: '72 Jam Lewat',
          actorLabel: 'Sistem Servio',
          timestampLabel: 'SLA Terlewati',
          note: 'Batas respon 3x24 jam mitra telah terlewati tanpa jawaban.',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Eskalasi Support',
          actorLabel: c.escalatedToSupport ? 'CS Prioritas' : 'Pelanggan',
          timestampLabel: c.escalatedToSupport
              ? 'Sudah dilaporkan'
              : 'Menunggu aksi Anda',
          note: c.escalatedToSupport
              ? (c.supportReportReason ??
                    'Laporan diteruskan ke Pusat Mediasi Servio.')
              : 'Anda berhak melaporkan keterlambatan ini ke CS Servio.',
          isCompleted: c.escalatedToSupport,
          isCurrent: !c.escalatedToSupport,
        ),
      ];
    }

    if (c.chosenSolution == ClaimSolutionType.refund) {
      final isApproved =
          c.status == AfterSalesMainStatus.awaitingReturn ||
          c.status == AfterSalesMainStatus.inResolution ||
          isCompleted;
      final stepIdx = c.refundBreakdown?.stepIndex ?? 0;
      final isProcessing =
          c.status == AfterSalesMainStatus.inResolution || stepIdx >= 1;
      return [
        ClaimTimelineStep(
          title: 'Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Tercatat',
          note: 'Pengajuan refund untuk ${c.itemTitle}.',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Ditinjau',
          actorLabel: c.partnerName,
          timestampLabel: isApproved ? 'Terverifikasi' : 'Menunggu mitra',
          note: 'Pemeriksaan kelayakan garansi oleh ${c.partnerName}.',
          isCompleted: isApproved,
          isCurrent: !isApproved,
        ),
        ClaimTimelineStep(
          title: 'Disetujui',
          actorLabel: c.partnerName,
          timestampLabel: isApproved ? 'Disetujui' : 'Menunggu',
          note: c.status == AfterSalesMainStatus.awaitingReturn
              ? 'Disetujui dengan retur fisik ke Gudang QC.'
              : 'Persetujuan refund dana pelanggan.',
          isCompleted: isProcessing || isCompleted,
          isCurrent: c.status == AfterSalesMainStatus.awaitingReturn,
        ),
        ClaimTimelineStep(
          title: 'Refund Diproses',
          actorLabel: 'Finance Servio',
          timestampLabel: isCompleted
              ? 'Selesai'
              : (isProcessing ? 'Diproses' : 'Menunggu'),
          note:
              'Pencairan ${CurrencyFormatter.formatIdr(c.refundBreakdown?.totalRefundIdr ?? c.claimAmountIdr)} ke S-Pay.',
          isCompleted: isCompleted,
          isCurrent: isProcessing && !isCompleted,
        ),
        ClaimTimelineStep(
          title: 'Dana di S-Pay',
          actorLabel: 'S-Pay Escrow',
          timestampLabel: isCompleted ? 'Masuk S-Pay' : 'Menunggu',
          note: 'Dana refund tersedia di saldo Dompet Refund S-Pay.',
          isCompleted: isCompleted,
        ),
      ];
    }

    if (c.chosenSolution == ClaimSolutionType.rework) {
      final op = c.reworkJobInfo?.status ?? 'ASSIGNED';
      final isAssigned = c.status != AfterSalesMainStatus.submitted;
      final isAccepted =
          isCompleted ||
          op == 'ACCEPTED' ||
          op == 'OTW' ||
          op == 'IN_PROGRESS' ||
          op == 'DONE';
      final isOtw =
          isCompleted || op == 'OTW' || op == 'IN_PROGRESS' || op == 'DONE';
      final tech = c.reworkJobInfo?.technicianName ?? 'Teknisi Resmi';
      return [
        ClaimTimelineStep(
          title: 'Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Tercatat',
          note: 'Pengajuan perbaikan ulang garansi Rp 0.',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Ditugaskan',
          actorLabel: c.partnerName,
          timestampLabel: isAssigned ? 'Ditugaskan' : 'Menunggu',
          note: 'Penugasan $tech untuk kunjungan ulang.',
          isCompleted: isAssigned,
          isCurrent: !isAssigned,
        ),
        ClaimTimelineStep(
          title: 'Teknisi Terima',
          actorLabel: tech,
          timestampLabel: isAccepted ? 'Diterima' : 'Menunggu',
          note: '$tech menerima jadwal kunjungan ulang.',
          isCompleted: isAccepted,
          isCurrent: isAssigned && !isAccepted,
        ),
        ClaimTimelineStep(
          title: 'Teknisi OTW',
          actorLabel: tech,
          timestampLabel: isOtw ? 'Dalam perjalanan' : 'Menunggu',
          note: 'Teknisi menuju lokasi pelanggan.',
          isCompleted: isOtw && op != 'OTW',
          isCurrent: op == 'OTW',
        ),
        ClaimTimelineStep(
          title: 'Pengerjaan Rp 0',
          actorLabel: tech,
          timestampLabel: isCompleted
              ? 'Tuntas'
              : (op == 'IN_PROGRESS' ? 'Berlangsung' : 'Menunggu'),
          note: 'Perbaikan ulang garansi tanpa biaya tambahan.',
          isCompleted: isCompleted || op == 'DONE',
          isCurrent: op == 'IN_PROGRESS',
        ),
        ClaimTimelineStep(
          title: 'Selesai',
          actorLabel: 'Pelanggan & Mitra',
          timestampLabel: isCompleted ? 'Selesai' : 'Menunggu',
          note: 'Verifikasi hasil perbaikan tuntas.',
          isCompleted: isCompleted,
        ),
      ];
    }

    // Replacement flow
    final requiresReturn = c.physicalReturnInfo?.requiresPhysicalReturn ?? true;
    final rep = c.replacementShipment;
    final isShipped =
        rep?.shippingStatus == 'SHIPPED' ||
        rep?.shippingStatus == 'DELIVERED' ||
        isCompleted;

    if (requiresReturn) {
      final addressIssued = c.status != AfterSalesMainStatus.submitted;
      final returnShipped = c.returnTrackingNumber != null || isCompleted;
      final qcDone = c.physicalReturnInfo?.qcInspection != null || isCompleted;
      return [
        ClaimTimelineStep(
          title: 'Diajukan',
          actorLabel: 'Pelanggan',
          timestampLabel: 'Tercatat',
          note: 'Klaim tukar unit baru diajukan.',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Alamat Terbit',
          actorLabel: c.partnerName,
          timestampLabel: addressIssued ? 'Terbit' : 'Menunggu',
          note: 'Alamat retur Gudang QC diterbitkan.',
          isCompleted: addressIssued,
          isCurrent: !addressIssued,
        ),
        ClaimTimelineStep(
          title: 'Kirim Retur',
          actorLabel: 'Pelanggan',
          timestampLabel: returnShipped ? 'Dikirim' : 'Menunggu resi',
          note: returnShipped
              ? 'Resi retur: ${c.returnTrackingNumber ?? "-"}'
              : 'Kirim barang rusak dan isi formulir retur 6-field.',
          isCompleted: returnShipped,
          isCurrent: addressIssued && !returnShipped,
        ),
        ClaimTimelineStep(
          title: 'Toko QC',
          actorLabel: c.partnerName,
          timestampLabel: qcDone ? 'Lolos QC' : 'Menunggu QC',
          note: 'Pemeriksaan fisik unit retur di Gudang QC.',
          isCompleted: qcDone,
          isCurrent: returnShipped && !qcDone,
        ),
        ClaimTimelineStep(
          title: 'Kirim Unit Baru',
          actorLabel: rep?.courierName ?? 'Kurir Pengganti',
          timestampLabel: isShipped ? 'Dikirim' : 'Menunggu',
          note:
              'Unit pengganti baru dikirim gratis (Ongkir Rp 0).',
          isCompleted: isCompleted || rep?.shippingStatus == 'DELIVERED',
          isCurrent: isShipped && !isCompleted,
        ),
        ClaimTimelineStep(
          title: 'Selesai',
          actorLabel: 'Pelanggan',
          timestampLabel: isCompleted ? 'Diterima' : 'Menunggu',
          note: 'Unit pengganti diterima baik oleh pelanggan.',
          isCompleted: isCompleted,
        ),
      ];
    }

    // Replacement without physical return (5-step)
    final isReviewed = c.status != AfterSalesMainStatus.submitted;
    return [
      ClaimTimelineStep(
        title: 'Diajukan',
        actorLabel: 'Pelanggan',
        timestampLabel: 'Tercatat',
        note: 'Klaim penggantian unit tanpa retur fisik.',
        isCompleted: true,
      ),
      ClaimTimelineStep(
        title: 'Ditinjau',
        actorLabel: c.partnerName,
        timestampLabel: isReviewed ? 'Selesai' : 'Menunggu',
        note: 'Peninjauan bukti kerusakan oleh toko.',
        isCompleted: isReviewed,
        isCurrent: !isReviewed,
      ),
      ClaimTimelineStep(
        title: 'Disetujui',
        actorLabel: c.partnerName,
        timestampLabel: isReviewed ? 'Tanpa Retur Fisik' : 'Menunggu',
        note: 'Penggantian unit disetujui tanpa pengiriman balik.',
        isCompleted: isShipped,
      ),
      ClaimTimelineStep(
        title: 'Kirim Unit Baru',
        actorLabel: rep?.courierName ?? 'Kurir Toko',
        timestampLabel: isShipped ? 'Dikirim' : 'Menunggu',
        note: 'Unit baru dikirim bebas ongkir (Rp 0).',
        isCompleted: isCompleted || rep?.shippingStatus == 'DELIVERED',
        isCurrent: isShipped && !isCompleted,
      ),
      ClaimTimelineStep(
        title: 'Selesai',
        actorLabel: 'Pelanggan',
        timestampLabel: isCompleted ? 'Selesai' : 'Menunggu',
        note: 'Unit pengganti diterima baik.',
        isCompleted: isCompleted,
      ),
    ];
  }
}

class _TimelineStepPill extends StatelessWidget {
  const _TimelineStepPill({
    required this.index,
    required this.step,
    required this.isSelected,
    required this.onTap,
  });

  final int index;
  final ClaimTimelineStep step;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final bg = isSelected
        ? colors.primary
        : (step.isCompleted ? colors.successSubtle : colors.surfaceSoft);
    final fg = isSelected
        ? ServioColorTokens.onPrimary
        : (step.isCompleted ? colors.success : colors.textSecondary);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.pillAll,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: AppRadius.pillAll,
          border: Border.all(
            color: isSelected
                ? colors.primary
                : (step.isCurrent ? colors.primaryBright : colors.border),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              step.isCompleted
                  ? PhosphorIconsFill.checkCircle
                  : PhosphorIconsRegular.circle,
              size: 16,
              color: fg,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              '$index. ${step.title}',
              style: textTheme.caption.copyWith(
                color: fg,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
