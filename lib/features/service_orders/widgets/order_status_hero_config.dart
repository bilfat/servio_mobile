import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../shared/widgets/status_badge.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';

/// Semantic action identifiers emitted by [CurrentOrderStatusPanel].
enum OrderStatusActionType {
  payNow,
  trackTechnician,
  reviewDiagnosis,
  changeSparepartSource,
  confirmCompletion,
  viewProof,
  rebookSurveyFree,
  claimWarranty,
  giveReview,
  cancelOrder,
  viewSpayRefund,
  openSummary,
  openHistory,
  respondReschedule,
}

/// Button descriptor for primary/secondary hero actions.
class OrderStatusActionConfig {
  const OrderStatusActionConfig({
    required this.type,
    required this.label,
    required this.icon,
  });

  final OrderStatusActionType type;
  final String label;
  final IconData icon;
}

/// Exhaustive hero status configuration for all 27 [ServiceOrderSubStatus] cases.
class OrderStatusHeroConfig {
  const OrderStatusHeroConfig({
    required this.title,
    required this.mainStatusLabel,
    required this.tone,
    required this.icon,
    required this.responsibleParty,
    required this.nextStepHint,
    this.contextChipLabel,
    this.lastCompletedStep,
    this.showCountdown = false,
    this.countdownPrefix,
    this.primaryAction,
    this.secondaryAction,
  });

  final String title;
  final String mainStatusLabel;
  final StatusBadgeTone tone;
  final IconData icon;
  final String responsibleParty;
  final String nextStepHint;
  final String? contextChipLabel;
  final String? lastCompletedStep;
  final bool showCountdown;
  final String? countdownPrefix;
  final OrderStatusActionConfig? primaryAction;
  final OrderStatusActionConfig? secondaryAction;

  static const _pay = OrderStatusActionConfig(
    type: OrderStatusActionType.payNow,
    label: 'Bayar Sekarang',
    icon: PhosphorIconsRegular.creditCard,
  );
  static const _track = OrderStatusActionConfig(
    type: OrderStatusActionType.trackTechnician,
    label: 'Lacak Teknisi',
    icon: PhosphorIconsRegular.navigationArrow,
  );
  static const _reviewDiag = OrderStatusActionConfig(
    type: OrderStatusActionType.reviewDiagnosis,
    label: 'Tinjau & Setujui Diagnosa',
    icon: PhosphorIconsRegular.clipboardText,
  );
  static const _sparepart = OrderStatusActionConfig(
    type: OrderStatusActionType.changeSparepartSource,
    label: 'Ubah Sumber Sparepart',
    icon: PhosphorIconsRegular.package,
  );
  static const _confirm = OrderStatusActionConfig(
    type: OrderStatusActionType.confirmCompletion,
    label: 'Konfirmasi Pekerjaan Selesai',
    icon: PhosphorIconsRegular.checkCircle,
  );
  static const _proof = OrderStatusActionConfig(
    type: OrderStatusActionType.viewProof,
    label: 'Lihat Bukti',
    icon: PhosphorIconsRegular.images,
  );
  static const _rebook = OrderStatusActionConfig(
    type: OrderStatusActionType.rebookSurveyFree,
    label: 'Pesan Ulang Bebas Survei',
    icon: PhosphorIconsRegular.arrowClockwise,
  );
  static const _warranty = OrderStatusActionConfig(
    type: OrderStatusActionType.claimWarranty,
    label: 'Ajukan Garansi',
    icon: PhosphorIconsRegular.shieldCheck,
  );
  static const _review = OrderStatusActionConfig(
    type: OrderStatusActionType.giveReview,
    label: 'Beri Ulasan',
    icon: PhosphorIconsRegular.star,
  );
  static const _cancel = OrderStatusActionConfig(
    type: OrderStatusActionType.cancelOrder,
    label: 'Batalkan Pesanan',
    icon: PhosphorIconsRegular.xCircle,
  );
  static const _spay = OrderStatusActionConfig(
    type: OrderStatusActionType.viewSpayRefund,
    label: 'Cek Saldo S-Pay',
    icon: PhosphorIconsRegular.wallet,
  );
  static const _summary = OrderStatusActionConfig(
    type: OrderStatusActionType.openSummary,
    label: 'Ringkasan Lengkap',
    icon: PhosphorIconsRegular.fileText,
  );
  static const _history = OrderStatusActionConfig(
    type: OrderStatusActionType.openHistory,
    label: 'Riwayat Aktivitas',
    icon: PhosphorIconsRegular.clockCounterClockwise,
  );
  static const _reschedule = OrderStatusActionConfig(
    type: OrderStatusActionType.respondReschedule,
    label: 'Tanggapi Jadwal Ulang',
    icon: PhosphorIconsRegular.calendarDots,
  );

  /// Resolves a semantic [OrderStatusHeroConfig] exhaustively for [order.subStatus].
  factory OrderStatusHeroConfig.fromOrder(ServiceOrderModel order) {
    final lastStep =
        order.timeline.isNotEmpty ? order.timeline.first.title : null;
    final hasDeadline = order.paymentDeadline != null;

    final (
      StatusBadgeTone tone,
      IconData icon,
      String chip,
      bool showCountdown,
      String? countdownPrefix,
      OrderStatusActionConfig primary,
      OrderStatusActionConfig secondary,
    ) = switch (order.subStatus) {
      ServiceOrderSubStatus.diagnosisPending => (StatusBadgeTone.warning, PhosphorIconsFill.creditCard, 'Biaya Survei', hasDeadline, 'Batas bayar', _pay, _cancel),
      ServiceOrderSubStatus.executionPending => (StatusBadgeTone.warning, PhosphorIconsFill.wallet, 'Tagihan Pengerjaan', hasDeadline, 'Batas bayar', _pay, _cancel),
      ServiceOrderSubStatus.paymentOverdue => (StatusBadgeTone.error, PhosphorIconsFill.warning, 'Pembayaran Terlambat', hasDeadline, 'Tenggat', _pay, _cancel),
      ServiceOrderSubStatus.unassigned => (StatusBadgeTone.primary, PhosphorIconsFill.userPlus, 'Menunggu Mitra', false, null, _summary, _cancel),
      ServiceOrderSubStatus.assignedPending => (StatusBadgeTone.primary, PhosphorIconsFill.clock, 'Konfirmasi Teknisi', false, null, _history, _cancel),
      ServiceOrderSubStatus.workerAccepted => (StatusBadgeTone.primary, PhosphorIconsFill.calendarCheck, '${order.scheduledDateLabel} · ${order.scheduledTimeLabel}', false, null, _history, _cancel),
      ServiceOrderSubStatus.rescheduleProposed => (StatusBadgeTone.warning, PhosphorIconsFill.calendarDots, 'Jadwal Ulang', false, null, _reschedule, _cancel),
      ServiceOrderSubStatus.workerOtw => (StatusBadgeTone.info, PhosphorIconsFill.navigationArrow, 'ETA ${order.trackingEtaMinutes} mnt · ${order.trackingDistanceKm.toStringAsFixed(1)} km', false, null, _track, _history),
      ServiceOrderSubStatus.workerArrived => (StatusBadgeTone.info, PhosphorIconsFill.mapPin, 'Teknisi di Lokasi', false, null, _track, _history),
      ServiceOrderSubStatus.diagnosing => (StatusBadgeTone.info, PhosphorIconsFill.magnifyingGlass, 'Pemeriksaan Unit', false, null, _history, _summary),
      ServiceOrderSubStatus.waitingCustomerConsent => (
        StatusBadgeTone.warning,
        PhosphorIconsFill.clipboardText,
        order.diagnosis != null ? 'Diagnosa v${order.diagnosis!.version}' : 'Menunggu Persetujuan',
        hasDeadline,
        'Batas persetujuan',
        _reviewDiag,
        _sparepart,
      ),
      ServiceOrderSubStatus.inPersonConsentRecorded => (StatusBadgeTone.info, PhosphorIconsFill.handshake, 'Persetujuan Langsung', false, null, _reviewDiag, _sparepart),
      ServiceOrderSubStatus.priceApproved => (StatusBadgeTone.success, PhosphorIconsFill.checkCircle, 'Biaya Disetujui', false, null, _summary, _history),
      ServiceOrderSubStatus.executing => (StatusBadgeTone.info, PhosphorIconsFill.wrench, 'Pengerjaan Aktif', false, null, _history, _summary),
      ServiceOrderSubStatus.workFinished => (StatusBadgeTone.info, PhosphorIconsFill.camera, 'Bukti Siap Diperiksa', false, null, _proof, _confirm),
      ServiceOrderSubStatus.waitingWorkerCloseVisit => (StatusBadgeTone.info, PhosphorIconsFill.clipboard, 'Penutupan Kunjungan', false, null, _proof, _history),
      ServiceOrderSubStatus.visitClosed => (StatusBadgeTone.info, PhosphorIconsFill.sealCheck, 'Kunjungan Ditutup', false, null, _confirm, _proof),
      ServiceOrderSubStatus.awaitingCustomerConfirmation => (StatusBadgeTone.success, PhosphorIconsFill.sealCheck, 'Dana Escrow Siap Dilepas', hasDeadline, 'Auto-selesai', _confirm, _proof),
      ServiceOrderSubStatus.completedNormal => (StatusBadgeTone.success, PhosphorIconsFill.shieldCheck, 'Garansi ${order.warrantyDays} Hari', false, null, order.isReviewed ? _proof : _review, _warranty),
      ServiceOrderSubStatus.autoCompleted72h => (StatusBadgeTone.success, PhosphorIconsFill.shieldCheck, 'Garansi ${order.warrantyDays} Hari', false, null, order.isReviewed ? _proof : _review, _warranty),
      ServiceOrderSubStatus.cancelledBeforeOtw => (StatusBadgeTone.error, PhosphorIconsFill.xCircle, 'Dibatalkan', false, null, _summary, order.isSurveyPaid ? _spay : _history),
      ServiceOrderSubStatus.cancelledDiagnosisUnpaid => (StatusBadgeTone.error, PhosphorIconsFill.xCircle, 'Kedaluwarsa Bayar', false, null, _summary, _history),
      ServiceOrderSubStatus.cancelledPriceRejected => (StatusBadgeTone.error, PhosphorIconsFill.xCircle, 'Biaya Ditolak', false, null, _summary, _history),
      ServiceOrderSubStatus.cancelledSparepartUnavailable => (StatusBadgeTone.error, PhosphorIconsFill.package, 'Bebas Survei Rp 0', false, null, _rebook, _history),
      ServiceOrderSubStatus.cancelledRemoteTimeout => (StatusBadgeTone.error, PhosphorIconsFill.clockCountdown, 'Batas Waktu Habis', false, null, _summary, _history),
      ServiceOrderSubStatus.cancelledOperationalFailure => (StatusBadgeTone.error, PhosphorIconsFill.warningOctagon, 'Kendala Mitra', false, null, _summary, order.isSurveyPaid ? _spay : _history),
      ServiceOrderSubStatus.cancelledProviderRejected => (StatusBadgeTone.error, PhosphorIconsFill.prohibit, 'Ditolak Mitra', false, null, _summary, order.isSurveyPaid ? _spay : _history),
    };

    return OrderStatusHeroConfig(
      title: order.subStatus.labelId,
      mainStatusLabel: order.mainStatus.labelId,
      tone: tone,
      icon: icon,
      responsibleParty: order.subStatus.responsibleParty,
      nextStepHint: order.subStatus.nextStepHint,
      contextChipLabel: chip,
      lastCompletedStep: lastStep,
      showCountdown: showCountdown,
      countdownPrefix: countdownPrefix,
      primaryAction: primary,
      secondaryAction: secondary,
    );
  }
}
