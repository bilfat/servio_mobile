import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_motion.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/floating_toast.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';

/// Structured 8/9-tab Complete Order Summary modal for Worker (`CompleteOrderSummaryModal`).
enum WorkerSummaryTab {
  all('Semua Kategori', 'Semua Bagian'),
  info('A. Info Umum', 'A. Info Umum & Identitas Order'),
  scheduleLocation('B. Jadwal & Lokasi', 'B. Jadwal & Lokasi Pengerjaan'),
  customerComplaint('C. Pelanggan & Keluhan', 'C. Data Pelanggan & Keluhan Awal'),
  diagnosisQuote('D. Diagnosa & Penawaran', 'D. Hasil Diagnosa & Penawaran Kerja'),
  spareparts('E. Sparepart', 'E. Daftar Sparepart & Material'),
  executionProof('F. Pelaksanaan & Proof', 'F. Pelaksanaan & Bukti Uji Hasil'),
  paymentEscrow('G. Pembayaran & Escrow', 'G. Status Pembayaran & Escrow'),
  warrantyHistory('H. Garansi & Riwayat', 'H. Garansi Purnajual & Riwayat'),
  cancellation('I. Pembatalan & Refund', 'I. Pembatalan & Refund 100% S-Pay');

  const WorkerSummaryTab(this.tabLabel, this.sectionTitle);

  final String tabLabel;
  final String sectionTitle;
}

class WorkerOrderSummarySheet extends StatefulWidget {
  const WorkerOrderSummarySheet({super.key, required this.order});

  final ServiceOrderModel order;

  static Future<void> show(
    BuildContext context, {
    required ServiceOrderModel order,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Ringkasan Lengkap Pesanan Jasa',
      subtitle: '${order.orderNumber} · Dokumentasi Terstruktur A–I',
      stickyFooter: ServioButton.primary(
        label: 'Tutup Ringkasan',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: WorkerOrderSummarySheet(order: order),
    );
  }

  @override
  State<WorkerOrderSummarySheet> createState() =>
      _WorkerOrderSummarySheetState();
}

class _WorkerOrderSummarySheetState extends State<WorkerOrderSummarySheet> {
  WorkerSummaryTab _selectedTab = WorkerSummaryTab.all;
  bool _copied = false;

  bool get _hasCancellation =>
      widget.order.mainStatus == ServiceOrderMainStatus.cancelled ||
      widget.order.assignmentStatus == 'REJECTED' ||
      (widget.order.cancelReason?.trim().isNotEmpty ?? false);

  List<WorkerSummaryTab> get _tabs => [
    WorkerSummaryTab.all,
    WorkerSummaryTab.info,
    WorkerSummaryTab.scheduleLocation,
    WorkerSummaryTab.customerComplaint,
    WorkerSummaryTab.diagnosisQuote,
    WorkerSummaryTab.spareparts,
    WorkerSummaryTab.executionProof,
    WorkerSummaryTab.paymentEscrow,
    WorkerSummaryTab.warrantyHistory,
    if (_hasCancellation) WorkerSummaryTab.cancellation,
  ];

  List<WorkerSummaryTab> get _sections => _tabs
      .where((t) => t != WorkerSummaryTab.all)
      .toList(growable: false);

  Future<void> _copyOrderNumber() async {
    await Clipboard.setData(ClipboardData(text: widget.order.orderNumber));
    if (!mounted) return;
    setState(() => _copied = true);
    FloatingToast.show(
      context,
      message: 'Nomor order ${widget.order.orderNumber} disalin.',
      type: ToastType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final visibleSections = _selectedTab == WorkerSummaryTab.all
        ? _sections
        : <WorkerSummaryTab>[_selectedTab];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.skyLight,
            borderRadius: AppRadius.inputAll,
            border: Border.all(color: colors.border),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    PhosphorIconsFill.fileText,
                    size: 18,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    child: Text(
                      widget.order.orderNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tabularStyle(
                        textTheme.bodyPrimary.copyWith(
                          color: colors.primaryBright,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              InkWell(
                key: const Key('worker_summary_copy_button'),
                onTap: _copyOrderNumber,
                borderRadius: AppRadius.pillAll,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.sm,
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _copied
                              ? PhosphorIconsBold.check
                              : PhosphorIconsRegular.copy,
                          size: 15,
                          color: _copied ? colors.success : colors.primaryBright,
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Flexible(
                          child: Text(
                            _copied ? 'Tersalin!' : 'Salin Nomor Order',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.caption.copyWith(
                              color: _copied ? colors.success : colors.primaryBright,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final tab in _tabs) ...[
                _SummaryTabPill(
                  label: tab.tabLabel,
                  selected: _selectedTab == tab,
                  onTap: () {
                    AppMotion.selectionHaptic();
                    setState(() => _selectedTab = tab);
                  },
                ),
                if (tab != _tabs.last) const SizedBox(width: AppSpacing.xs),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        for (final section in visibleSections)
          _WorkerSummarySectionCard(section: section, order: widget.order),
      ],
    );
  }
}

class _SummaryTabPill extends StatelessWidget {
  const _SummaryTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: AppRadius.pillAll,
        child: Ink(
          decoration: BoxDecoration(
            color: selected ? colors.primary : colors.surfaceSoft,
            borderRadius: AppRadius.pillAll,
            border: Border.all(
              color: selected ? colors.primary : colors.border,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: AppRadius.pillAll,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: textTheme.caption.copyWith(
                    color: selected
                        ? ServioColorTokens.onPrimary
                        : colors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WorkerSummarySectionCard extends StatelessWidget {
  const _WorkerSummarySectionCard({required this.section, required this.order});

  final WorkerSummaryTab section;
  final ServiceOrderModel order;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.cardAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            section.sectionTitle,
            style: textTheme.h3.copyWith(color: colors.primaryBright),
          ),
          const SizedBox(height: AppSpacing.sm),
          ..._buildRows(),
        ],
      ),
    );
  }

  List<Widget> _buildRows() {
    final diag = order.diagnosis;
    final proof = order.proof;
    final refundAmount = order.refundAmountIdr ??
        (order.surveyFee > 0 ? order.surveyFee : 50000);

    return switch (section) {
      WorkerSummaryTab.all => const <Widget>[],
      WorkerSummaryTab.info => [
        _SummaryRow(label: 'Nomor Order', value: order.orderNumber),
        _SummaryRow(label: 'ID Order', value: order.id),
        _SummaryRow(label: 'Status Operasional', value: order.subStatus.labelId),
        _SummaryRow(label: 'Layanan', value: order.serviceTitle),
        _SummaryRow(
          label: 'Kategori',
          value:
              '${order.categoryName ?? 'Servis & Perbaikan'} · ${order.subcategoryName ?? 'Standar'}',
        ),
        _SummaryRow(label: 'Mitra Penyedia', value: order.providerName),
        _SummaryRow(
          label: 'Teknisi Bertugas',
          value: order.workerName ?? 'Teknisi Terjadwal',
          isLast: true,
        ),
      ],
      WorkerSummaryTab.scheduleLocation => [
        _SummaryRow(
          label: 'Mode Layanan',
          value: order.serviceMode == 'WORKSHOP'
              ? 'Bengkel / Workshop'
              : 'Kunjungan ke Rumah',
        ),
        _SummaryRow(
          label: 'Jadwal Kunjungan',
          value: '${order.scheduledDateLabel} · ${order.scheduledTimeLabel}',
        ),
        _SummaryRow(label: 'Alamat Lengkap', value: order.addressStreet),
        _SummaryRow(label: 'Kota / Area', value: order.cityLabel),
        if (order.addressNotes.isNotEmpty)
          _SummaryRow(label: 'Catatan Akses', value: order.addressNotes),
        _SummaryRow(
          label: 'Status Tracking',
          value: order.trackingStatus.labelId,
          isLast: true,
        ),
      ],
      WorkerSummaryTab.customerComplaint => [
        _SummaryRow(
          label: 'Nama Pelanggan',
          value: order.customerName ?? 'Pelanggan Servio',
        ),
        _SummaryRow(
          label: 'Kontak Pelanggan',
          value: order.customerPhone ?? '-',
        ),
        _SummaryRow(label: 'Perangkat / Unit', value: order.brand),
        _SummaryRow(label: 'Keluhan Awal', value: order.issueDetails),
        if (order.symptoms.isNotEmpty)
          _SummaryRow(label: 'Gejala', value: order.symptoms.join(', ')),
        _SummaryRow(
          label: 'Foto Lampiran',
          value: order.attachmentNames.isEmpty
              ? 'Tidak ada lampiran'
              : order.attachmentNames.join(', '),
          isLast: true,
        ),
      ],
      WorkerSummaryTab.diagnosisQuote =>
        diag == null
            ? [
                const _SummaryRow(
                  label: 'Status Diagnosa',
                  value: 'Belum dilakukan pemeriksaan unit di lokasi.',
                  isLast: true,
                ),
              ]
            : [
                _SummaryRow(label: 'Versi Diagnosa', value: 'v${diag.version}'),
                _SummaryRow(label: 'Temuan Lapangan', value: diag.findings),
                _SummaryRow(label: 'Akar Masalah', value: diag.rootCause),
                if (diag.recommendedActions.isNotEmpty)
                  _SummaryRow(
                    label: 'Rekomendasi Tindakan',
                    value: diag.recommendedActions.join('\n'),
                  ),
                _SummaryRow(
                  label: 'Rincian Jasa Kerja',
                  value: diag.workItems
                      .map(
                        (w) =>
                            '${w.title} (x${w.quantity}) — ${CurrencyFormatter.formatIdr(w.lineTotal)}',
                      )
                      .join('\n'),
                  isLast: true,
                ),
              ],
      WorkerSummaryTab.spareparts =>
        (diag == null || diag.spareparts.isEmpty)
            ? [
                const _SummaryRow(
                  label: 'Suku Cadang',
                  value: 'Tidak ada item sparepart tambahan.',
                  isLast: true,
                ),
              ]
            : [
                for (final sp in diag.spareparts)
                  _SummaryRow(
                    label: '${sp.name} (x${sp.quantity})',
                    value:
                        '${sp.source.shortLabel} · ${sp.source == SparepartSource.customerOwn ? 'Rp 0' : CurrencyFormatter.formatIdr(sp.lineTotal)}',
                  ),
                _SummaryRow(
                  label: 'Subtotal Sparepart',
                  value: CurrencyFormatter.formatIdr(order.sparepartTotal),
                  isLast: true,
                ),
              ],
      WorkerSummaryTab.executionProof =>
        proof == null
            ? [
                const _SummaryRow(
                  label: 'Bukti Kerja',
                  value: 'Belum ada dokumentasi selesai pekerjaan.',
                  isLast: true,
                ),
              ]
            : [
                _SummaryRow(
                  label: 'Status Verifikasi',
                  value: proof.status.labelId,
                ),
                _SummaryRow(label: 'Ringkasan Kerja', value: proof.summary),
                _SummaryRow(
                  label: 'Foto Before / After',
                  value:
                      '${proof.beforeLabels.length} Before · ${proof.afterLabels.length} After',
                ),
                _SummaryRow(
                  label: 'Hasil Uji Kualitas',
                  value: proof.testedParameters
                      .map((p) => '${p.parameter}: ${p.value} (${p.standard})')
                      .join('\n'),
                  isLast: true,
                ),
              ],
      WorkerSummaryTab.paymentEscrow => [
        _SummaryRow(
          label: 'Biaya Survei / Diagnosa',
          value: order.surveyFee > 0
              ? CurrencyFormatter.formatIdr(order.surveyFee)
              : 'Gratis (Rp 0)',
        ),
        _SummaryRow(
          label: 'Nilai Jasa & Bahan Disetujui',
          value: diag != null
              ? CurrencyFormatter.formatIdr(order.executionGrossTotal)
              : 'Menunggu Diagnosa',
        ),
        _SummaryRow(
          label: 'Status Pelunasan',
          value: (order.mainStatus == ServiceOrderMainStatus.completed ||
                  order.isExecutionPaid)
              ? 'Lunas'
              : 'Menunggu Penyelesaian',
        ),
        const _SummaryRow(
          label: 'Administrasi Escrow',
          value:
              'Seluruh pencairan hak dan administrasi ditangani terpusat oleh sistem SERVIO.',
          isLast: true,
        ),
      ],
      WorkerSummaryTab.warrantyHistory => [
        _SummaryRow(
          label: 'Garansi Layanan',
          value: order.warrantyDays > 0
              ? 'Garansi Resmi ${order.warrantyDays} Hari Servio'
              : 'Tanpa Garansi Tambahan',
        ),
        _SummaryRow(
          label: 'Catatan Log Aktivitas',
          value: '${order.timeline.length} catatan historis terverifikasi',
          isLast: true,
        ),
      ],
      WorkerSummaryTab.cancellation => [
        _SummaryRow(
          label: 'Pihak Terkait',
          value: order.cancelledByName ?? order.providerName,
        ),
        _SummaryRow(
          label: 'Waktu Pembatalan',
          value: order.cancelledAtLabel ?? 'Tercatat di sistem',
        ),
        _SummaryRow(
          label: 'Alasan',
          value: order.cancelReason ?? 'Pesanan dibatalkan / ditolak.',
        ),
        _SummaryRow(
          label: 'Jaminan Pengembalian S-Pay',
          value: 'Refund 100% (${CurrencyFormatter.formatIdr(refundAmount)})',
          isLast: true,
        ),
      ],
    };
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.microLabel.copyWith(color: colors.textMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: textTheme.bodySecondary.copyWith(color: colors.textPrimary),
          ),
        ],
      ),
    );
  }
}
