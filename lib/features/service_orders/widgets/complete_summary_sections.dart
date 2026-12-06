import 'package:flutter/material.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/utils/currency_formatter.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Section identifiers for [CompleteSummarySheet] (`Semua` + Bagian `A..I`).
enum SummarySectionFilter {
  all('Semua', 'Semua Bagian'),
  partA('Bagian A', 'A. Identitas Order'),
  partB('Bagian B', 'B. Keluhan Awal'),
  partC('Bagian C', 'C. Lokasi & Jadwal'),
  partD('Bagian D', 'D. Teknisi & Tracking'),
  partE('Bagian E', 'E. Diagnosa'),
  partF('Bagian F', 'F. Sparepart'),
  partG('Bagian G', 'G. Bukti & Pengujian'),
  partH('Bagian H', 'H. Rincian Biaya'),
  partI('Bagian I', 'I. Timeline Audit'),
  cancellationRefund(
    'Pembatalan & Refund',
    'I. Pembatalan & Refund 100% S-Pay',
  );

  const SummarySectionFilter(this.tabLabel, this.sectionTitle);

  final String tabLabel;
  final String sectionTitle;
}

/// Renders one documentation section (`A` through `I`) of [ServiceOrderModel].
class CompleteSummarySectionCard extends StatelessWidget {
  const CompleteSummarySectionCard({
    super.key,
    required this.section,
    required this.order,
  });

  final SummarySectionFilter section;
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
          ..._buildRows(context),
        ],
      ),
    );
  }

  List<Widget> _buildRows(BuildContext context) {
    final diag = order.diagnosis;
    final proof = order.proof;
    return switch (section) {
      SummarySectionFilter.all => const <Widget>[],
      SummarySectionFilter.partA => [
        _SummaryLine(label: 'Nomor Order', value: order.orderNumber),
        _SummaryLine(label: 'ID Order', value: order.id),
        _SummaryLine(label: 'Status Utama', value: order.mainStatus.labelId),
        _SummaryLine(label: 'Sub-Status', value: order.subStatus.labelId),
        _SummaryLine(label: 'Layanan', value: order.serviceTitle),
        _SummaryLine(label: 'Mitra Bengkel', value: order.providerName),
        _SummaryLine(label: 'Garansi', value: '${order.warrantyDays} Hari'),
        _SummaryLine(label: 'Dibuat', value: order.createdAtLabel, isLast: true),
      ],
      SummarySectionFilter.partB => [
        _SummaryLine(label: 'Unit / Perangkat', value: order.brand),
        _SummaryLine(label: 'Keluhan Awal', value: order.issueDetails),
        _SummaryLine(
          label: 'Lampiran Foto',
          value: order.attachmentNames.isEmpty
              ? 'Tidak ada lampiran'
              : order.attachmentNames.join(', '),
          isLast: true,
        ),
      ],
      SummarySectionFilter.partC => [
        _SummaryLine(label: 'Alamat', value: order.addressStreet),
        _SummaryLine(label: 'Kota / Area', value: order.cityLabel),
        if (order.addressNotes.isNotEmpty)
          _SummaryLine(label: 'Catatan Alamat', value: order.addressNotes),
        _SummaryLine(label: 'Mode Jadwal', value: order.scheduleMode),
        _SummaryLine(
          label: 'Jadwal Kunjungan',
          value: '${order.scheduledDateLabel} · ${order.scheduledTimeLabel}',
          isLast: true,
        ),
      ],
      SummarySectionFilter.partD => [
        _SummaryLine(
          label: 'Teknisi Bertugas',
          value: order.workerName ?? 'Belum ditugaskan',
        ),
        _SummaryLine(
          label: 'Kontak Teknisi',
          value: order.workerPhone ?? '-',
        ),
        _SummaryLine(
          label: 'Status Tracking',
          value: order.trackingStatus.labelId,
        ),
        _SummaryLine(
          label: 'ETA & Jarak',
          value: order.trackingActive
              ? '${order.trackingEtaMinutes} mnt (${order.trackingDistanceKm.toStringAsFixed(1)} km)'
              : 'Tidak aktif',
          isLast: true,
        ),
      ],
      SummarySectionFilter.partE => diag == null
          ? [const _SummaryLine(label: 'Status', value: 'Belum ada diagnosa.', isLast: true)]
          : [
              _SummaryLine(label: 'Versi Diagnosa', value: 'v${diag.version}'),
              _SummaryLine(label: 'Temuan', value: diag.findings),
              _SummaryLine(label: 'Akar Masalah', value: diag.rootCause),
              _SummaryLine(
                label: 'Tindakan Kerja',
                value: diag.workItems
                    .map(
                      (w) =>
                          '${w.title} (${CurrencyFormatter.formatIdr(w.price)})',
                    )
                    .join('\n'),
                isLast: true,
              ),
            ],
      SummarySectionFilter.partF => (diag == null || diag.spareparts.isEmpty)
          ? [const _SummaryLine(label: 'Sparepart', value: 'Tidak ada item sparepart.', isLast: true)]
          : [
              for (final part in diag.spareparts)
                _SummaryLine(
                  label: '${part.name} (x${part.quantity})',
                  value:
                      '${part.source.label} · ${part.source == SparepartSource.customerOwn ? 'Rp 0' : CurrencyFormatter.formatIdr(part.lineTotal)}',
                ),
              _SummaryLine(
                label: 'Subtotal Sparepart',
                value: CurrencyFormatter.formatIdr(order.sparepartTotal),
                tabular: true,
                isLast: true,
              ),
            ],
      SummarySectionFilter.partG => proof == null
          ? [const _SummaryLine(label: 'Bukti Kerja', value: 'Belum diunggah teknisi.', isLast: true)]
          : [
              _SummaryLine(label: 'Status Verifikasi', value: proof.status.labelId),
              _SummaryLine(label: 'Ringkasan Kerja', value: proof.summary),
              _SummaryLine(
                label: 'Parameter Uji',
                value: proof.testedParameters
                    .map((p) => '${p.parameter}: ${p.value}')
                    .join('\n'),
              ),
              _SummaryLine(
                label: 'Checklist SOP',
                value: '${proof.sopChecked.length} poin terpenuhi',
                isLast: true,
              ),
            ],
      SummarySectionFilter.partH => [
        _SummaryLine(
          label: 'Biaya Survei',
          value: order.surveyFee > 0
              ? CurrencyFormatter.formatIdr(order.surveyFee)
              : 'Gratis (Rp 0)',
          tabular: true,
        ),
        _SummaryLine(
          label: 'Biaya Jasa Kerja',
          value: CurrencyFormatter.formatIdr(order.workTotal),
          tabular: true,
        ),
        _SummaryLine(
          label: 'Sparepart & Material',
          value: CurrencyFormatter.formatIdr(order.sparepartTotal),
          tabular: true,
        ),
        if (order.surveyDeduction > 0)
          _SummaryLine(
            label: 'Potongan Survei',
            value: '-${CurrencyFormatter.formatIdr(order.surveyDeduction)}',
            tabular: true,
          ),
        _SummaryLine(
          label: 'Grand Total',
          value: CurrencyFormatter.formatIdr(order.grandTotal),
          tabular: true,
          isLast: true,
        ),
      ],
      SummarySectionFilter.partI => order.timeline.isEmpty
          ? [const _SummaryLine(label: 'Audit', value: 'Belum ada log aktivitas.', isLast: true)]
          : [
              for (var i = 0; i < order.timeline.length; i++)
                _SummaryLine(
                  label:
                      '${order.timeline[i].timestampLabel} · ${order.timeline[i].actor}',
                  value:
                      '${order.timeline[i].title}\n${order.timeline[i].description}',
                  isLast: i == order.timeline.length - 1,
                ),
            ],
      SummarySectionFilter.cancellationRefund => _buildCancellationRows(),
    };
  }

  List<Widget> _buildCancellationRows() {
    final isRejectedByProvider = order.providerDecisionStatus == 'REJECTED';
    final actorLabel = isRejectedByProvider
        ? 'Mitra Penyedia Jasa (${order.providerName})'
        : order.subStatus == ServiceOrderSubStatus.cancelledDiagnosisUnpaid ||
              order.subStatus == ServiceOrderSubStatus.cancelledRemoteTimeout
        ? 'Sistem SERVIO'
        : 'Pelanggan / Mitra Bengkel';
    final refundableAmount = order.isExecutionPaid
        ? order.grandTotal
        : (order.isSurveyPaid ? order.surveyFee : 0);

    return [
      _SummaryLine(
        label: 'Alasan Pembatalan / Penolakan',
        value:
            order.cancelReason ??
            'Pesanan dibatalkan pada tahap ${order.subStatus.labelId}.',
      ),
      _SummaryLine(
        label: 'Status Pengembalian Dana',
        value: refundableAmount > 0
            ? 'Refund 100% Berhasil ke S-Pay Pelanggan'
            : 'Tidak ada dana tertahan (Belum dibayar)',
      ),
      _SummaryLine(
        label: 'Nominal Refund S-Pay',
        value: CurrencyFormatter.formatIdr(refundableAmount),
        tabular: true,
      ),
      _SummaryLine(
        label: 'Pihak yang Membatalkan / Menolak',
        value: actorLabel,
        isLast: true,
      ),
    ];
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine({
    required this.label,
    required this.value,
    this.tabular = false,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool tabular;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final valStyle = textTheme.bodySecondary.copyWith(
      color: colors.textPrimary,
      fontWeight: FontWeight.w600,
    );

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.caption.copyWith(
              color: colors.textMuted,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: tabular ? AppTypography.tabularStyle(valStyle) : valStyle,
          ),
        ],
      ),
    );
  }
}
