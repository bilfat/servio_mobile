import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/servio_bottom_sheet.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../service_orders/models/service_order_enums.dart';
import '../../service_orders/models/service_order_models.dart';

/// Worker-facing chronological Activity History & Upcoming Planned Steps modal (`OrderActivityHistoryModal`).
class WorkerActivityHistorySheet extends StatelessWidget {
  const WorkerActivityHistorySheet({super.key, required this.order});

  final ServiceOrderModel order;

  static Future<void> show(
    BuildContext context, {
    required ServiceOrderModel order,
  }) {
    return ServioBottomSheet.show<void>(
      context,
      title: 'Riwayat Aktivitas & Log Pesanan',
      subtitle: '${order.orderNumber} · Tahap ${order.currentStage.number} dari 14',
      stickyFooter: ServioButton.primary(
        label: 'Tutup Riwayat',
        onPressed: () => Navigator.of(context).pop(),
      ),
      child: WorkerActivityHistorySheet(order: order),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final events = order.timeline;
    final upcomingSteps = _resolveUpcomingSteps(order);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(
              PhosphorIconsFill.checkCircle,
              size: 16,
              color: colors.success,
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                'Aktivitas Terverifikasi (${events.length} Catatan)',
                style: textTheme.caption.copyWith(
                  color: colors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              'Kronologis',
              style: textTheme.microLabel.copyWith(color: colors.textMuted),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (events.isEmpty)
          Container(
            padding: AppSpacing.cardPadding,
            decoration: BoxDecoration(
              color: colors.surfaceSoft,
              borderRadius: AppRadius.inputAll,
              border: Border.all(color: colors.border),
            ),
            child: Text(
              'Belum ada aktivitas tercatat untuk pesanan ini.',
              style: textTheme.bodySecondary.copyWith(color: colors.textMuted),
            ),
          )
        else
          for (final event in events) _TimelineEventTile(event: event),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: AppSpacing.cardPadding,
          decoration: BoxDecoration(
            color: colors.surfaceSoft,
            borderRadius: AppRadius.cardAll,
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    PhosphorIconsBold.info,
                    size: 16,
                    color: colors.primaryBright,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Text(
                      'Rencana Alur Berikutnya (Tahapan Masa Depan)',
                      style: textTheme.bodySecondary.copyWith(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              if (upcomingSteps.isEmpty)
                Text(
                  order.mainStatus == ServiceOrderMainStatus.completed
                      ? 'Seluruh tahapan layanan telah selesai tuntas dan garansi resmi telah aktif.'
                      : 'Siklus pesanan telah dihentikan pada status ${order.subStatus.labelId}.',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                )
              else ...[
                Text(
                  'Langkah berikut dijadwalkan berjalan setelah kondisi saat ini terpenuhi:',
                  style: textTheme.caption.copyWith(
                    color: colors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                for (var i = 0; i < upcomingSteps.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: colors.sky,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${i + 1}',
                            style: AppTypography.tabularStyle(
                              textTheme.microLabel.copyWith(
                                color: colors.primaryBright,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            upcomingSteps[i],
                            style: textTheme.caption.copyWith(
                              color: colors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  static List<String> _resolveUpcomingSteps(ServiceOrderModel order) {
    if (order.mainStatus == ServiceOrderMainStatus.completed ||
        order.mainStatus == ServiceOrderMainStatus.cancelled) {
      return const [];
    }
    final assignmentStatus = order.assignmentStatus?.toUpperCase() ?? '';
    return switch (order.subStatus) {
      ServiceOrderSubStatus.diagnosisPending => const [
        'Verifikasi Pembayaran Biaya Diagnosis oleh Finance 06',
        'Peninjauan & Konfirmasi Penerimaan oleh Mitra Penyedia Jasa',
        'Penugasan Teknisi Lapangan Bersertifikasi',
      ],
      ServiceOrderSubStatus.unassigned => const [
        'Penugasan Teknisi Lapangan Bersertifikasi',
        'Kunjungan ke Alamat Pelanggan sesuai Jadwal',
      ],
      ServiceOrderSubStatus.assignedPending => const [
        'Konfirmasi Kesiapan Keberangkatan oleh Teknisi',
        'Perjalanan Menuju Lokasi Kunjungan',
      ],
      ServiceOrderSubStatus.workerAccepted ||
      ServiceOrderSubStatus.rescheduleProposed =>
        assignmentStatus == 'REJECTED'
            ? const [
                'Penugasan Teknisi Lapangan Pengganti oleh Mitra',
                'Kunjungan ke Alamat Pelanggan sesuai Jadwal',
              ]
            : const [
                'Keberangkatan Teknisi Menuju Lokasi Kunjungan',
                'Investigasi Kerusakan & Pengajuan Estimasi Biaya',
              ],
      ServiceOrderSubStatus.workerOtw || ServiceOrderSubStatus.workerArrived =>
        const [
          'Pemeriksaan Kerusakan Unit di Lokasi',
          'Persetujuan Estimasi Biaya oleh Pelanggan',
          'Pengerjaan Fisik & Pengujian Fungsi',
        ],
      ServiceOrderSubStatus.diagnosing ||
      ServiceOrderSubStatus.waitingCustomerConsent => const [
        'Persetujuan Rincian Biaya oleh Pelanggan',
        'Pengerjaan Fisik & Pengujian Hasil Kerja',
        'Penerbitan Invoice Pelunasan & Pembayaran',
      ],
      ServiceOrderSubStatus.inPersonConsentRecorded ||
      ServiceOrderSubStatus.priceApproved ||
      ServiceOrderSubStatus.executing => const [
        'Penyelesaian Pengerjaan Fisik & Laporan Dokumentasi',
        'Pelunasan Biaya Pengerjaan ke Rekening Escrow',
        'Penutupan Kunjungan Fisik oleh Teknisi',
      ],
      ServiceOrderSubStatus.workFinished ||
      ServiceOrderSubStatus.executionPending ||
      ServiceOrderSubStatus.paymentOverdue => const [
        'Pelunasan Tagihan Pengerjaan oleh Pelanggan',
        'Teknisi Merapikan Area & Menutup Kunjungan',
        'Konfirmasi Tuntas Pelanggan & Pengaktifan Garansi',
      ],
      ServiceOrderSubStatus.waitingWorkerCloseVisit => const [
        'Penutupan Kunjungan Fisik oleh Teknisi',
        'Konfirmasi Tuntas Pelanggan & Pengaktifan Garansi',
      ],
      ServiceOrderSubStatus.visitClosed ||
      ServiceOrderSubStatus.awaitingCustomerConfirmation => const [
        'Konfirmasi Pekerjaan Tuntas oleh Pelanggan',
        'Masa Tahan Escrow 120 Jam & Pengaktifan Garansi',
      ],
      _ => const [],
    };
  }
}

class _TimelineEventTile extends StatelessWidget {
  const _TimelineEventTile({required this.event});

  final ServiceOrderTimelineEvent event;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final wibTime = event.timestampLabel.toUpperCase().contains('WIB') ||
            event.timestampLabel.toLowerCase().contains('lalu') ||
            event.timestampLabel.toLowerCase().contains('baru')
        ? event.timestampLabel
        : '${event.timestampLabel} WIB';
    final badgeTone = _actorTone(event.actor);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: AppSpacing.cardPadding,
      decoration: BoxDecoration(
        color: colors.surfaceSoft,
        borderRadius: AppRadius.inputAll,
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              StatusBadge(
                label: event.actor,
                tone: badgeTone,
                compact: true,
              ),
              Text(
                wibTime,
                style: AppTypography.tabularStyle(
                  textTheme.microLabel.copyWith(color: colors.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            event.title,
            style: textTheme.bodySecondary.copyWith(
              color: colors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (event.description.trim().isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              event.description,
              style: textTheme.caption.copyWith(color: colors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }

  StatusBadgeTone _actorTone(String actor) {
    final upper = actor.toUpperCase();
    if (upper.contains('TEKNISI') || upper.contains('WORKER') || upper.contains('AHMAD')) {
      return StatusBadgeTone.success;
    }
    if (upper.contains('PELANGGAN') || upper.contains('CUSTOMER')) {
      return StatusBadgeTone.info;
    }
    if (upper.contains('FINANCE')) {
      return StatusBadgeTone.warning;
    }
    if (upper.contains('SISTEM')) {
      return StatusBadgeTone.neutral;
    }
    return StatusBadgeTone.primary;
  }
}
