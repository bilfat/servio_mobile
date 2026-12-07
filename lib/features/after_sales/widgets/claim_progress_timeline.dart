import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../models/after_sales_models.dart';

/// Vertical chronological timeline for after-sales & warranty claims (`CUST-24`).
/// Combines adaptive branch stages with live dynamic steps from [WarrantyClaimCaseModel].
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

  static const Set<String> _runtimeEventTitles = <String>{
    'bukti tambahan dikirim',
    'solusi alternatif disetujui',
    'solusi ditolak',
    'eskalasi ke dukungan servio',
    'biaya tambahan disetujui',
    'unit pengganti diterima',
    'resi retur dikirim',
    'barang retur dikirim',
    'klaim garansi selesai',
  };

  List<ClaimTimelineStep> get _effectiveSteps {
    final c = widget.claimCase;
    if (c == null) return widget.steps;
    final adaptive = _buildAdaptiveSteps(c);
    final runtimeSteps = c.timelineSteps
        .where(
          (s) =>
              _runtimeEventTitles.contains(s.title.toLowerCase()) ||
              s.timestampLabel == 'Baru saja',
        )
        .toList(growable: false);
    if (runtimeSteps.isEmpty) return adaptive;

    // Insert dynamic runtime events chronologically before the first
    // uncompleted / terminal step (never after "Selesai" or "Dana di S-Pay").
    final terminalIdx = adaptive.lastIndexWhere(
      (s) => !s.isCompleted && !s.isCurrent,
    );
    final insertAt = terminalIdx > 0 ? terminalIdx : adaptive.length;
    return <ClaimTimelineStep>[
      ...adaptive.sublist(0, insertAt),
      ...runtimeSteps,
      ...adaptive.sublist(insertAt),
    ];
  }

  @override
  void initState() {
    super.initState();
    _syncDefaultSelection();
  }

  @override
  void didUpdateWidget(covariant ClaimProgressTimeline oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.claimCase?.status != widget.claimCase?.status ||
        oldWidget.claimCase?.timelineSteps.length !=
            widget.claimCase?.timelineSteps.length) {
      _syncDefaultSelection();
    }
  }

  void _syncDefaultSelection() {
    final steps = _effectiveSteps;
    final activeIdx = steps.indexWhere((s) => s.isCurrent);
    if (activeIdx >= 0) {
      _selectedIndex = activeIdx;
      return;
    }
    final lastCompleted = steps.lastIndexWhere((s) => s.isCompleted);
    _selectedIndex = lastCompleted >= 0 ? lastCompleted : 0;
  }

  void _openStepSheet(ClaimTimelineStep step, int number) {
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
    final clampedSelected = _selectedIndex.clamp(0, steps.length - 1);

    return GlassContainer(
      tier: GlassTier.solid,
      borderRadius: AppRadius.cardAll,
      padding: AppSpacing.cardPadding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < steps.length; i++)
            _VerticalTimelineStepRow(
              step: steps[i],
              isLast: i == steps.length - 1,
              isExpanded: i == clampedSelected || steps[i].isCurrent,
              onTap: () {
                setState(() => _selectedIndex = i);
                _openStepSheet(steps[i], i + 1);
              },
            ),
        ],
      ),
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
          note: 'Mitra meninjau kelengkapan data dan bukti kendala.',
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
          title: 'Terlambat (>3 Hari)',
          actorLabel: 'Sistem Servio',
          timestampLabel: 'Melewati Batas',
          note: 'Batas waktu respon 3 hari mitra terlewati tanpa jawaban.',
          isCompleted: true,
        ),
        ClaimTimelineStep(
          title: 'Laporkan ke Support',
          actorLabel: c.escalatedToSupport ? 'Dukungan Servio' : 'Pelanggan',
          timestampLabel: c.escalatedToSupport
              ? 'Sudah dilaporkan'
              : 'Menunggu tindakan Anda',
          note: c.escalatedToSupport
              ? (c.supportReportReason ??
                    'Laporan diteruskan ke Pusat Mediasi Servio.')
              : 'Anda dapat melaporkan keterlambatan ini ke Dukungan Servio.',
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
              ? 'Disetujui dengan pengiriman balik barang untuk verifikasi.'
              : 'Persetujuan pengembalian dana pelanggan.',
          isCompleted: isProcessing || isCompleted,
          isCurrent: c.status == AfterSalesMainStatus.awaitingReturn,
        ),
        ClaimTimelineStep(
          title: 'Refund Diproses',
          actorLabel: 'Keuangan Servio',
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
          actorLabel: 'Saldo S-Pay',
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
          title: 'Teknisi Menuju Lokasi',
          actorLabel: tech,
          timestampLabel: isOtw ? 'Dalam perjalanan' : 'Menunggu',
          note: 'Teknisi sedang menuju lokasi pelanggan.',
          isCompleted: isOtw && op != 'OTW',
          isCurrent: op == 'OTW',
        ),
        ClaimTimelineStep(
          title: 'Pengerjaan Rp 0',
          actorLabel: tech,
          timestampLabel: isCompleted
              ? 'Tuntas'
              : (op == 'IN_PROGRESS' ? 'Berlangsung' : 'Menunggu'),
          note: 'Perbaikan ulang garansi tanpa biaya jasa.',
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
          note: 'Alamat pengembalian barang toko telah diterbitkan.',
          isCompleted: addressIssued,
          isCurrent: !addressIssued,
        ),
        ClaimTimelineStep(
          title: 'Kirim Retur',
          actorLabel: 'Pelanggan',
          timestampLabel: returnShipped ? 'Dikirim' : 'Menunggu resi',
          note: returnShipped
              ? 'Resi retur: ${c.returnTrackingNumber ?? "-"}'
              : 'Kirim barang rusak dan isi data pengiriman retur.',
          isCompleted: returnShipped,
          isCurrent: addressIssued && !returnShipped,
        ),
        ClaimTimelineStep(
          title: 'Pemeriksaan Toko',
          actorLabel: c.partnerName,
          timestampLabel: qcDone ? 'Terverifikasi' : 'Menunggu pemeriksaan',
          note: 'Pemeriksaan kondisi barang retur oleh toko.',
          isCompleted: qcDone,
          isCurrent: returnShipped && !qcDone,
        ),
        ClaimTimelineStep(
          title: 'Kirim Unit Baru',
          actorLabel: rep?.courierName ?? 'Kurir Pengganti',
          timestampLabel: isShipped ? 'Dikirim' : 'Menunggu',
          note: 'Unit pengganti baru dikirim gratis (Ongkir Rp 0).',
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
        note: 'Klaim penggantian unit tanpa pengiriman balik.',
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
        timestampLabel: isReviewed ? 'Tanpa Kirim Balik' : 'Menunggu',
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

class _VerticalTimelineStepRow extends StatelessWidget {
  const _VerticalTimelineStepRow({
    required this.step,
    required this.isLast,
    required this.isExpanded,
    required this.onTap,
  });

  final ClaimTimelineStep step;
  final bool isLast;
  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final nodeColor = step.isCompleted
        ? colors.success
        : (step.isCurrent ? colors.primaryBright : colors.textMuted);

    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.inputAll,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    const SizedBox(height: 2),
                    Icon(
                      step.isCompleted
                          ? PhosphorIconsFill.checkCircle
                          : (step.isCurrent
                                ? PhosphorIconsFill.dotOutline
                                : PhosphorIconsRegular.circle),
                      size: 18,
                      color: nodeColor,
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(
                          width: 2,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          color: step.isCompleted ? colors.success : colors.border,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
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
                              step.title,
                              style: textTheme.bodyPrimary.copyWith(
                                color: step.isCurrent || step.isCompleted
                                    ? colors.textPrimary
                                    : colors.textMuted,
                                fontWeight: step.isCurrent
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                              ),
                            ),
                            Text(
                              step.timestampLabel,
                              style: textTheme.microLabel.copyWith(
                                color: step.isCurrent
                                    ? colors.primaryBright
                                    : colors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        step.actorLabel,
                        style: textTheme.microLabel.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                      if (isExpanded && step.note.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          step.note,
                          style: textTheme.caption.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
