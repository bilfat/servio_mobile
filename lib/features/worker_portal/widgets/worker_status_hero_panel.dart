import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/theme/app_typography.dart';
import '../../../features/service_orders/models/service_order_enums.dart';
import '../../../features/service_orders/models/service_order_models.dart';
import '../../../shared/widgets/glass_container.dart';
import '../../../shared/widgets/servio_button.dart';
import '../../../shared/widgets/status_badge.dart';
import '../controllers/worker_order_transitions.dart';

/// Clean informational Status Hero Panel displaying current service stage and quick modals.
class WorkerStatusHeroPanel extends StatelessWidget {
  const WorkerStatusHeroPanel({
    super.key,
    required this.order,
    this.onOpenMaterials,
    this.onOpenSummaryModal,
    this.onOpenActivityHistoryModal,
    this.onOpenFollowUpDraft,
  });

  final ServiceOrderModel order;
  final VoidCallback? onOpenMaterials;
  final VoidCallback? onOpenSummaryModal;
  final VoidCallback? onOpenActivityHistoryModal;
  final VoidCallback? onOpenFollowUpDraft;

  static bool isActiveWorkStage(ServiceOrderModel order) =>
      order.subStatus == ServiceOrderSubStatus.diagnosing ||
      order.subStatus == ServiceOrderSubStatus.waitingCustomerConsent ||
      order.subStatus == ServiceOrderSubStatus.priceApproved ||
      order.subStatus == ServiceOrderSubStatus.inPersonConsentRecorded ||
      order.subStatus == ServiceOrderSubStatus.executing;

  @override
  Widget build(BuildContext context) {
    final colors = context.servioColors;
    final textTheme = context.servioText;
    final spec = _resolveBranch(order);
    final showMaterialsBtn =
        onOpenMaterials != null && isActiveWorkStage(order);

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
            children: [
              StatusBadge(
                label: spec.badge,
                icon: spec.icon,
                tone: spec.tone,
                compact: true,
              ),
              StatusBadge(
                label: 'Tahap ${order.currentStage.number}/14',
                tone: StatusBadgeTone.neutral,
                compact: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            spec.headline,
            style: textTheme.h2.copyWith(color: colors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            spec.description,
            style: textTheme.bodySecondary.copyWith(color: colors.textSecondary),
          ),
          if (_hasQuickModalBar || showMaterialsBtn) ...[
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                if (onOpenSummaryModal != null)
                  ServioButton.outline(
                    label: 'Ringkasan Order',
                    icon: PhosphorIconsRegular.fileText,
                    isExpanded: false,
                    onPressed: onOpenSummaryModal,
                  ),
                if (onOpenActivityHistoryModal != null)
                  ServioButton.outline(
                    label: 'Riwayat Aktivitas',
                    icon: PhosphorIconsRegular.clockClockwise,
                    isExpanded: false,
                    onPressed: onOpenActivityHistoryModal,
                  ),
                if (showMaterialsBtn)
                  ServioButton.outline(
                    key: const Key('worker_active_work_materials_btn'),
                    label: 'Kelola Sparepart & Material',
                    icon: PhosphorIconsRegular.package,
                    isExpanded: false,
                    onPressed: onOpenMaterials,
                  ),
                if (order.followUpDraft != null &&
                    onOpenFollowUpDraft != null)
                  ServioButton.workerHighContrast(
                    label: 'Lanjutkan Perbaikan',
                    icon: PhosphorIconsBold.arrowClockwise,
                    workerTone: WorkerButtonTone.warning,
                    isExpanded: false,
                    onPressed: onOpenFollowUpDraft,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  bool get _hasQuickModalBar =>
      onOpenSummaryModal != null ||
      onOpenActivityHistoryModal != null ||
      (order.followUpDraft != null && onOpenFollowUpDraft != null);

  _HeroSpec _resolveBranch(ServiceOrderModel current) {
    if (current.mainStatus == ServiceOrderMainStatus.cancelled ||
        current.assignmentStatus == 'REJECTED') {
      return (
        badge: current.assignmentStatus == 'REJECTED'
            ? 'PENUGASAN DITOLAK'
            : 'ORDER DIBATALKAN',
        headline: current.assignmentStatus == 'REJECTED'
            ? 'Penugasan Dikembalikan ke Provider'
            : 'Pesanan Tidak Dilanjutkan',
        description: current.cancelReason ??
            'Alokasi order ini sudah ditutup dengan perlindungan penuh.',
        icon: PhosphorIconsFill.xCircle,
        tone: StatusBadgeTone.error,
      );
    }
    if (current.mainStatus == ServiceOrderMainStatus.completed) {
      return (
        badge: 'GARANSI ${current.warrantyDays} HARI',
        headline: 'Pekerjaan Tuntas (${current.warrantyDays} Hari Garansi)',
        description: 'Dana diteruskan aman dan garansi layanan telah diterbitkan.',
        icon: PhosphorIconsFill.sealCheck,
        tone: StatusBadgeTone.success,
      );
    }
    return switch (current.subStatus) {
      ServiceOrderSubStatus.unassigned => (
        badge: 'MENUNGGU PENUGASAN',
        headline: 'Menunggu Penugasan Admin Bengkel',
        description: 'Order akan aktif setelah bengkel menunjuk teknisi bertugas.',
        icon: PhosphorIconsFill.hourglassMedium,
        tone: StatusBadgeTone.neutral,
      ),
      ServiceOrderSubStatus.assignedPending => (
        badge: 'BATAS RESPON 30 MENIT',
        headline: 'Penugasan Baru Menunggu Konfirmasi',
        description: 'Tinjau alamat & keluhan sebelum menerima tugas ini.',
        icon: PhosphorIconsFill.clock,
        tone: StatusBadgeTone.warning,
      ),
      ServiceOrderSubStatus.diagnosisPending => (
        badge: 'MENUNGGU PEMERIKSAAN',
        headline: 'Menunggu Pemeriksaan & Diagnosis Unit',
        description:
            'Mulai perjalanan ke lokasi sesuai jadwal untuk pemeriksaan unit.',
        icon: PhosphorIconsFill.stethoscope,
        tone: StatusBadgeTone.warning,
      ),
      ServiceOrderSubStatus.rescheduleProposed => (
        badge: 'USULAN JADWAL ULANG',
        headline: 'Menunggu Konfirmasi Jadwal Baru',
        description:
            'Usulan jadwal kunjungan sedang ditinjau sebelum keberangkatan.',
        icon: PhosphorIconsFill.calendarDots,
        tone: StatusBadgeTone.warning,
      ),
      ServiceOrderSubStatus.workerAccepted => (
        badge: WorkerOrderTransitions.isFutureSchedule(current)
            ? 'TERJADWAL MENDATANG'
            : 'SIAP BERANGKAT HARI INI',
        headline:
            'Jadwal: ${current.scheduledDateLabel} · ${current.scheduledTimeLabel}',
        description: WorkerOrderTransitions.isFutureSchedule(current)
            ? 'Tombol Mulai Perjalanan aktif saat memasuki hari jadwal kunjungan.'
            : 'Pastikan perlengkapan lengkap sebelum memulai perjalanan.',
        icon: PhosphorIconsFill.calendarCheck,
        tone: StatusBadgeTone.info,
      ),
      ServiceOrderSubStatus.workerOtw => (
        badge: 'MENUJU LOKASI',
        headline: 'Menuju Lokasi Pelanggan',
        description: 'Tujuan: ${current.addressStreet}, ${current.cityLabel}.',
        icon: PhosphorIconsFill.navigationArrow,
        tone: StatusBadgeTone.primary,
      ),
      ServiceOrderSubStatus.workerArrived => (
        badge: 'TIBA DI LOKASI',
        headline: 'Siap Memeriksa Unit',
        description: 'Ambil foto kondisi awal sebelum memulai pembongkaran unit.',
        icon: PhosphorIconsFill.mapPin,
        tone: StatusBadgeTone.warning,
      ),
      ServiceOrderSubStatus.diagnosing => (
        badge: 'DIAGNOSIS BERLANGSUNG',
        headline: 'Susun Temuan & Rincian Biaya',
        description: 'Isi Form Diagnosis & Harga untuk persetujuan pelanggan.',
        icon: PhosphorIconsFill.stethoscope,
        tone: StatusBadgeTone.primary,
      ),
      ServiceOrderSubStatus.waitingCustomerConsent => (
        badge: 'MENUNGGU PERSETUJUAN',
        headline: 'Menunggu Persetujuan Biaya Pelanggan',
        description:
            'Jika pelanggan setuju secara lisan di lokasi, catat melalui tombol di bawah.',
        icon: PhosphorIconsFill.hourglassMedium,
        tone: StatusBadgeTone.warning,
      ),
      ServiceOrderSubStatus.priceApproved ||
      ServiceOrderSubStatus.inPersonConsentRecorded => (
        badge: 'BIAYA DISETUJUI',
        headline: 'Siap Memulai Pengerjaan Fisik',
        description:
            'Estimasi disetujui. Mulai eksekusi dan dokumentasi perbaikan.',
        icon: PhosphorIconsFill.wrench,
        tone: StatusBadgeTone.success,
      ),
      ServiceOrderSubStatus.executing => (
        badge: 'SEDANG DIKERJAKAN',
        headline: 'Eksekusi Lapangan Berlangsung',
        description:
            'Catat material terpasang dan lengkapi bukti selesai pekerjaan.',
        icon: PhosphorIconsFill.gearSix,
        tone: StatusBadgeTone.primary,
      ),
      ServiceOrderSubStatus.waitingWorkerCloseVisit => (
        badge: 'PEMBAYARAN LUNAS',
        headline: 'Siap Tutup Kunjungan',
        description:
            'Pelanggan telah melunasi tagihan. Tekan Akhiri Kunjungan untuk serah terima.',
        icon: PhosphorIconsFill.checkCircle,
        tone: StatusBadgeTone.success,
      ),
      ServiceOrderSubStatus.workFinished ||
      ServiceOrderSubStatus.executionPending ||
      ServiceOrderSubStatus.paymentOverdue => (
        badge: 'MENUNGGU PELUNASAN',
        headline: current.isExecutionPaid
            ? 'Pelunasan Diterima — Siap Tutup Kunjungan'
            : 'Menunggu Pembayaran Sisa Tagihan Pelanggan',
        description: current.isExecutionPaid
            ? 'Tutup kunjungan sekarang.'
            : 'Gunakan Lapor Kendala Pembayaran jika pelanggan terkendala di tempat.',
        icon: PhosphorIconsFill.wallet,
        tone: StatusBadgeTone.warning,
      ),
      _ => (
        badge: 'BATAS KONFIRMASI 72 JAM',
        headline: 'Kunjungan Ditutup — Menunggu Konfirmasi Pelanggan',
        description:
            'Order otomatis selesai dalam 72 jam jika tidak ada kendala.',
        icon: PhosphorIconsFill.shieldCheck,
        tone: StatusBadgeTone.info,
      ),
    };
  }
}

/// Sticky bottom action footer inside [FocusedPageScaffold.bottomBar] matching Website stage actions.
class WorkerJobStickyFooter extends StatelessWidget {
  const WorkerJobStickyFooter({
    super.key,
    required this.order,
    required this.onAccept,
    required this.onReject,
    required this.onStartTrip,
    required this.onArrive,
    required this.onOpenDiagnosis,
    required this.onOpenInPersonConsent,
    required this.onStartExecution,
    required this.onOpenFinishWork,
    required this.onCloseVisit,
    required this.onReportIssue,
    this.onOpenFollowUpDraft,
  });

  final ServiceOrderModel order;
  final VoidCallback onAccept;
  final VoidCallback onReject;
  final VoidCallback onStartTrip;
  final VoidCallback onArrive;
  final VoidCallback onOpenDiagnosis;
  final VoidCallback onOpenInPersonConsent;
  final VoidCallback onStartExecution;
  final VoidCallback onOpenFinishWork;
  final VoidCallback onCloseVisit;
  final VoidCallback onReportIssue;
  final VoidCallback? onOpenFollowUpDraft;

  @override
  Widget build(BuildContext context) {
    return KeyedSubtree(
      key: const Key('worker_job_sticky_footer'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: _buildStageControl(context),
      ),
    );
  }

  Widget _buildStageControl(BuildContext context) {
    if (order.mainStatus == ServiceOrderMainStatus.cancelled ||
        order.assignmentStatus == 'REJECTED') {
      if (order.followUpDraft != null && onOpenFollowUpDraft != null) {
        return ServioButton.workerHighContrast(
          label: 'Ajukan Jadwal Lanjutan Rp 0',
          icon: PhosphorIconsBold.arrowClockwise,
          workerTone: WorkerButtonTone.warning,
          onPressed: onOpenFollowUpDraft,
        );
      }
      return const ServioButton.outline(
        label: 'Penugasan Ditutup / Dibatalkan',
        icon: PhosphorIconsRegular.xCircle,
        onPressed: null,
      );
    }

    if (order.mainStatus == ServiceOrderMainStatus.completed) {
      return const ServioButton.outline(
        label: 'Kunjungan & Layanan Selesai',
        icon: PhosphorIconsRegular.sealCheck,
        onPressed: null,
      );
    }

    switch (order.subStatus) {
      case ServiceOrderSubStatus.unassigned:
        return const ServioButton.outline(
          label: 'Menunggu Penugasan Admin',
          icon: PhosphorIconsRegular.hourglassMedium,
          onPressed: null,
        );
      case ServiceOrderSubStatus.assignedPending:
        return Row(
          children: [
            Expanded(
              child: ServioButton.outline(
                label: 'Tolak Tugas',
                icon: PhosphorIconsRegular.x,
                onPressed: onReject,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              flex: 2,
              child: ServioButton.workerHighContrast(
                label: 'Terima Tugas',
                icon: PhosphorIconsBold.check,
                workerTone: WorkerButtonTone.success,
                onPressed: onAccept,
              ),
            ),
          ],
        );
      case ServiceOrderSubStatus.rescheduleProposed:
        return const ServioButton.outline(
          label: 'Menunggu Konfirmasi Jadwal',
          icon: PhosphorIconsRegular.calendarDots,
          onPressed: null,
        );
      case ServiceOrderSubStatus.workerAccepted:
      case ServiceOrderSubStatus.diagnosisPending:
        final isFuture = WorkerOrderTransitions.isFutureSchedule(order);
        return ServioButton.workerHighContrast(
          label: isFuture
              ? 'Menunggu Jadwal (${order.scheduledDateLabel})'
              : 'Mulai Perjalanan',
          icon: PhosphorIconsBold.navigationArrow,
          onPressed: isFuture ? null : onStartTrip,
        );
      case ServiceOrderSubStatus.workerOtw:
        return ServioButton.workerHighContrast(
          label: 'Saya Sudah Tiba di Lokasi',
          icon: PhosphorIconsBold.mapPin,
          workerTone: WorkerButtonTone.warning,
          onPressed: onArrive,
        );
      case ServiceOrderSubStatus.workerArrived:
        return ServioButton.workerHighContrast(
          label: 'Mulai Pemeriksaan Unit',
          icon: PhosphorIconsBold.stethoscope,
          onPressed: onOpenDiagnosis,
        );
      case ServiceOrderSubStatus.diagnosing:
        return ServioButton.workerHighContrast(
          label: 'Buka Form Diagnosis & Harga',
          icon: PhosphorIconsBold.clipboardText,
          onPressed: onOpenDiagnosis,
        );
      case ServiceOrderSubStatus.waitingCustomerConsent:
        return ServioButton.workerHighContrast(
          label: 'Catat Persetujuan di Lokasi',
          icon: PhosphorIconsBold.handshake,
          workerTone: WorkerButtonTone.warning,
          onPressed: onOpenInPersonConsent,
        );
      case ServiceOrderSubStatus.priceApproved:
      case ServiceOrderSubStatus.inPersonConsentRecorded:
        return ServioButton.workerHighContrast(
          label: 'Mulai Pengerjaan Fisik',
          icon: PhosphorIconsBold.wrench,
          workerTone: WorkerButtonTone.success,
          onPressed: onStartExecution,
        );
      case ServiceOrderSubStatus.executing:
        return ServioButton.workerHighContrast(
          label: 'Selesaikan Pengerjaan Fisik',
          icon: PhosphorIconsBold.checkCircle,
          workerTone: WorkerButtonTone.success,
          onPressed: onOpenFinishWork,
        );
      case ServiceOrderSubStatus.waitingWorkerCloseVisit:
        return ServioButton.workerHighContrast(
          label: 'Akhiri Kunjungan (Tutup Kunjungan)',
          icon: PhosphorIconsBold.doorOpen,
          workerTone: WorkerButtonTone.success,
          onPressed: onCloseVisit,
        );
      case ServiceOrderSubStatus.workFinished:
        if (order.isExecutionPaid) {
          return ServioButton.workerHighContrast(
            label: 'Akhiri Kunjungan (Tutup Kunjungan)',
            icon: PhosphorIconsBold.doorOpen,
            workerTone: WorkerButtonTone.success,
            onPressed: onCloseVisit,
          );
        }
        return ServioButton.workerHighContrast(
          label: 'Laporkan Kendala Pembayaran',
          icon: PhosphorIconsBold.warning,
          workerTone: WorkerButtonTone.warning,
          onPressed: onReportIssue,
        );
      case ServiceOrderSubStatus.executionPending:
      case ServiceOrderSubStatus.paymentOverdue:
        return ServioButton.workerHighContrast(
          label: 'Laporkan Kendala Pembayaran',
          icon: PhosphorIconsBold.warning,
          workerTone: WorkerButtonTone.warning,
          onPressed: onReportIssue,
        );
      case ServiceOrderSubStatus.visitClosed:
      case ServiceOrderSubStatus.awaitingCustomerConfirmation:
        return const ServioButton.outline(
          label: 'Menunggu Konfirmasi Pelanggan',
          icon: PhosphorIconsRegular.shieldCheck,
          onPressed: null,
        );
      default:
        return const ServioButton.outline(
          label: 'Pantau Status Pesanan',
          icon: PhosphorIconsRegular.clipboardText,
          onPressed: null,
        );
    }
  }
}

typedef _HeroSpec = ({
  String badge,
  String headline,
  String description,
  IconData icon,
  StatusBadgeTone tone,
});
