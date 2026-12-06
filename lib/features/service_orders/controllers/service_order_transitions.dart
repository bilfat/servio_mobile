import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';

/// Pure state-transition helpers for `05B` [ServiceOrderModel] lifecycle operations.
class ServiceOrderTransitions {
  const ServiceOrderTransitions._();

  static const Set<ServiceOrderSubStatus> _payableSubStatuses = {
    ServiceOrderSubStatus.diagnosisPending,
    ServiceOrderSubStatus.executionPending,
    ServiceOrderSubStatus.paymentOverdue,
  };

  static const Set<ServiceOrderSubStatus> _consentSubStatuses = {
    ServiceOrderSubStatus.waitingCustomerConsent,
    ServiceOrderSubStatus.inPersonConsentRecorded,
    ServiceOrderSubStatus.diagnosing,
  };

  static const Set<ServiceOrderSubStatus> _completableSubStatuses = {
    ServiceOrderSubStatus.priceApproved,
    ServiceOrderSubStatus.executing,
    ServiceOrderSubStatus.workFinished,
    ServiceOrderSubStatus.waitingWorkerCloseVisit,
    ServiceOrderSubStatus.visitClosed,
    ServiceOrderSubStatus.awaitingCustomerConfirmation,
  };

  static const Set<ServiceOrderSubStatus> _trackableSubStatuses = {
    ServiceOrderSubStatus.workerAccepted,
    ServiceOrderSubStatus.workerOtw,
    ServiceOrderSubStatus.workerArrived,
  };

  static ServiceOrderModel? applyPayment(
    ServiceOrderModel current, {
    required ServicePaymentMethod method,
  }) {
    if (current.subStatus.isTerminal ||
        !_payableSubStatuses.contains(current.subStatus)) {
      return null;
    }

    final isSurveyPayment =
        current.subStatus == ServiceOrderSubStatus.diagnosisPending ||
        (!current.isSurveyPaid && current.diagnosis == null);

    if (isSurveyPayment) {
      return current.copyWith(
        isSurveyPaid: true,
        paymentMethod: method,
        clearPaymentDeadline: true,
        mainStatus: ServiceOrderMainStatus.scheduled,
        subStatus: ServiceOrderSubStatus.unassigned,
        timeline: prependEvent(
          current,
          title: 'Pembayaran Survei Berhasil (${method.code})',
          description:
              'Pesanan diteruskan ke ${current.providerName} untuk penugasan teknisi.',
          actor: 'Customer',
          subStatus: ServiceOrderSubStatus.unassigned,
        ),
      );
    }

    return current.copyWith(
      isExecutionPaid: true,
      paymentMethod: method,
      clearPaymentDeadline: true,
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.priceApproved,
      timeline: prependEvent(
        current,
        title: 'Pembayaran Pengerjaan Lunas (${method.code})',
        description:
            'Dana diamankan di Escrow Servio. Teknisi segera memulai pengerjaan.',
        actor: 'Customer',
        subStatus: ServiceOrderSubStatus.priceApproved,
      ),
    );
  }

  static ServiceOrderModel? applyDiagnosisApproval(ServiceOrderModel current) {
    if (current.subStatus.isTerminal ||
        current.diagnosis == null ||
        !_consentSubStatuses.contains(current.subStatus)) {
      return null;
    }

    final requiresPayment =
        current.remainingExecutionPayable > 0 && !current.isExecutionPaid;
    final nextMain = requiresPayment
        ? ServiceOrderMainStatus.pendingPayment
        : ServiceOrderMainStatus.inProgress;
    final nextSub = requiresPayment
        ? ServiceOrderSubStatus.executionPending
        : ServiceOrderSubStatus.priceApproved;

    return current.copyWith(
      mainStatus: nextMain,
      subStatus: nextSub,
      paymentDeadline: requiresPayment
          ? DateTime.now().add(const Duration(minutes: 30))
          : current.paymentDeadline,
      timeline: prependEvent(
        current,
        title: 'Diagnosa & Rincian Biaya Disetujui',
        description: requiresPayment
            ? 'Menunggu pelunasan sisa biaya pengerjaan.'
            : 'Biaya disetujui dan siap dikerjakan teknisi.',
        actor: 'Customer',
        subStatus: nextSub,
      ),
    );
  }

  static ServiceOrderModel? applyDiagnosisRejection(
    ServiceOrderModel current, {
    required String rejectReason,
  }) {
    final trimmed = rejectReason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        rejectReason,
        'rejectReason',
        'Alasan penolakan diagnosa wajib diisi.',
      );
    }
    if (current.subStatus.isTerminal ||
        current.diagnosis == null ||
        !_consentSubStatuses.contains(current.subStatus)) {
      return null;
    }

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.cancelled,
      subStatus: ServiceOrderSubStatus.cancelledPriceRejected,
      diagnosis: current.diagnosis?.copyWith(rejectReason: trimmed),
      cancelReason: trimmed,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: prependEvent(
        current,
        title: 'Diagnosa & Biaya Ditolak Pelanggan',
        description: 'Alasan: $trimmed',
        actor: 'Customer',
        subStatus: ServiceOrderSubStatus.cancelledPriceRejected,
      ),
    );
  }

  static ServiceOrderModel? applySparepartSources(
    ServiceOrderModel current,
    List<ServiceOrderSparepartItem> updatedParts,
  ) {
    final diagnosis = current.diagnosis;
    if (current.subStatus.isTerminal ||
        diagnosis == null ||
        !_consentSubStatuses.contains(current.subStatus)) {
      return null;
    }

    final nextVersion = diagnosis.version + 1;
    return current.copyWith(
      diagnosis: diagnosis.copyWith(
        version: nextVersion,
        spareparts: List<ServiceOrderSparepartItem>.unmodifiable(updatedParts),
      ),
      timeline: prependEvent(
        current,
        title: 'Sumber Sparepart Diperbarui (v$nextVersion)',
        description:
            'Total biaya pengerjaan diperbarui sesuai pilihan sumber sparepart.',
        actor: 'Customer',
        subStatus: current.subStatus,
      ),
    );
  }

  static ServiceOrderModel? applyCompletion(ServiceOrderModel current) {
    if (current.subStatus.isTerminal ||
        current.mainStatus != ServiceOrderMainStatus.inProgress ||
        !_completableSubStatuses.contains(current.subStatus)) {
      return null;
    }

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.completed,
      subStatus: ServiceOrderSubStatus.completedNormal,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: prependEvent(
        current,
        title: 'Penyelesaian Dikonfirmasi & Dana Escrow Dilepas',
        description:
            'Dana layanan dilepas ke ${current.providerName} dan garansi digital aktif.',
        actor: 'Customer',
        subStatus: ServiceOrderSubStatus.completedNormal,
      ),
    );
  }

  static ServiceOrderModel? applyCancellation(
    ServiceOrderModel current, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Alasan pembatalan wajib diisi.',
      );
    }
    if (current.subStatus.isTerminal) {
      return null;
    }

    final nextSub =
        current.subStatus == ServiceOrderSubStatus.diagnosisPending ||
            current.subStatus == ServiceOrderSubStatus.paymentOverdue
        ? ServiceOrderSubStatus.cancelledDiagnosisUnpaid
        : ServiceOrderSubStatus.cancelledBeforeOtw;

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.cancelled,
      subStatus: nextSub,
      cancelReason: trimmed,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: prependEvent(
        current,
        title: 'Pesanan Dibatalkan Pelanggan',
        description: 'Alasan: $trimmed',
        actor: 'Customer',
        subStatus: nextSub,
      ),
    );
  }

  static ServiceOrderModel? applyTrackingAdvance(ServiceOrderModel current) {
    if (current.subStatus.isTerminal ||
        !_trackableSubStatuses.contains(current.subStatus)) {
      return null;
    }
    return switch (current.trackingStatus) {
      TrackingStatus.inactive => current.copyWith(
        trackingActive: true,
        trackingStatus: TrackingStatus.departed,
        trackingEtaMinutes: 15,
        trackingDistanceKm: 4.2,
        trackingLat: -6.2615,
        trackingLng: 106.8106,
        trackingLastUpdatedLabel: 'Baru saja',
        isTelemetryStale: false,
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerOtw,
      ),
      TrackingStatus.departed => current.copyWith(
        trackingActive: true,
        trackingStatus: TrackingStatus.nearby,
        trackingEtaMinutes: 3,
        trackingDistanceKm: 0.6,
        trackingLat: -6.2562,
        trackingLng: 106.8142,
        trackingLastUpdatedLabel: 'Baru saja',
        isTelemetryStale: false,
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerOtw,
      ),
      TrackingStatus.nearby || TrackingStatus.arrived => current.copyWith(
        trackingActive: true,
        trackingStatus: TrackingStatus.arrived,
        trackingEtaMinutes: 0,
        trackingDistanceKm: 0.0,
        trackingLat: -6.2540,
        trackingLng: 106.8160,
        trackingLastUpdatedLabel: 'Baru saja',
        isTelemetryStale: false,
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerArrived,
      ),
    };
  }

  static ServiceOrderModel? applyTrackingRefresh(
    ServiceOrderModel current, {
    bool simulateDrift = true,
    String? updatedLabel,
  }) {
    final label = updatedLabel ?? 'Baru saja';
    if (!current.trackingActive ||
        current.trackingStatus == TrackingStatus.inactive ||
        current.trackingStatus == TrackingStatus.arrived) {
      return current.copyWith(
        trackingLastUpdatedLabel: label,
        isTelemetryStale: false,
      );
    }

    if (!simulateDrift) {
      return current.copyWith(
        trackingLastUpdatedLabel: label,
        isTelemetryStale: false,
      );
    }

    final nextDistance = (current.trackingDistanceKm - 0.2)
        .clamp(0.2, 50.0)
        .toDouble();
    final nextEta = current.trackingEtaMinutes > 1
        ? current.trackingEtaMinutes - 1
        : 1;
    final nextLat = double.parse(
      (current.trackingLat + 0.0008).toStringAsFixed(4),
    );
    final nextLng = double.parse(
      (current.trackingLng + 0.0007).toStringAsFixed(4),
    );

    return current.copyWith(
      trackingDistanceKm: double.parse(nextDistance.toStringAsFixed(1)),
      trackingEtaMinutes: nextEta,
      trackingLat: nextLat,
      trackingLng: nextLng,
      trackingLastUpdatedLabel: label,
      isTelemetryStale: false,
    );
  }

  static ServiceOrderModel? applyTrackingStale(
    ServiceOrderModel current, {
    required bool isStale,
  }) {
    return current.copyWith(
      isTelemetryStale: isStale,
      trackingLastUpdatedLabel: isStale ? '15 menit lalu' : 'Baru saja',
    );
  }

  static ServiceOrderModel? applyProposeReschedule(
    ServiceOrderModel current, {
    required String proposedDateLabel,
    required String proposedTimeLabel,
    required String reason,
  }) {
    if (current.subStatus.isTerminal) return null;
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.scheduled,
      subStatus: ServiceOrderSubStatus.rescheduleProposed,
      proposedDateLabel: proposedDateLabel.trim(),
      proposedTimeLabel: proposedTimeLabel.trim(),
      rescheduleReason: reason.trim(),
      timeline: prependEvent(
        current,
        title: 'Usulan Jadwal Ulang Diajukan Mitra',
        description:
            'Jadwal baru: ${proposedDateLabel.trim()} · ${proposedTimeLabel.trim()} (${reason.trim()})',
        actor: current.providerName,
        subStatus: ServiceOrderSubStatus.rescheduleProposed,
      ),
    );
  }

  static ServiceOrderModel? applyAcceptReschedule(ServiceOrderModel current) {
    if (current.subStatus != ServiceOrderSubStatus.rescheduleProposed) {
      return null;
    }
    final nextDate = current.proposedDateLabel ?? current.scheduledDateLabel;
    final nextTime = current.proposedTimeLabel ?? current.scheduledTimeLabel;
    final hasWorker =
        current.workerName != null && current.workerName!.trim().isNotEmpty;
    final nextSub = hasWorker
        ? ServiceOrderSubStatus.workerAccepted
        : ServiceOrderSubStatus.unassigned;

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.scheduled,
      subStatus: nextSub,
      scheduledDateLabel: nextDate,
      scheduledTimeLabel: nextTime,
      clearRescheduleProposal: true,
      timeline: prependEvent(
        current,
        title: 'Usulan Jadwal Ulang Disetujui',
        description: 'Jadwal kunjungan diperbarui ke $nextDate · $nextTime.',
        actor: 'Customer',
        subStatus: nextSub,
      ),
    );
  }

  static ServiceOrderModel? applyRejectReschedule(
    ServiceOrderModel current, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        reason,
        'reason',
        'Alasan penolakan jadwal ulang wajib diisi.',
      );
    }
    if (current.subStatus != ServiceOrderSubStatus.rescheduleProposed) {
      return null;
    }

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.cancelled,
      subStatus: ServiceOrderSubStatus.cancelledBeforeOtw,
      cancelReason: trimmed,
      clearRescheduleProposal: true,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: prependEvent(
        current,
        title: 'Usulan Jadwal Ulang Ditolak',
        description: 'Pesanan dibatalkan. Alasan: $trimmed',
        actor: 'Customer',
        subStatus: ServiceOrderSubStatus.cancelledBeforeOtw,
      ),
    );
  }

  static List<ServiceOrderTimelineEvent> prependEvent(
    ServiceOrderModel current, {
    required String title,
    required String description,
    required String actor,
    ServiceOrderSubStatus? subStatus,
  }) {
    return List<ServiceOrderTimelineEvent>.unmodifiable([
      event(
        id: 'tl-${current.id}-${current.timeline.length + 1}',
        title: title,
        description: description,
        actor: actor,
        subStatus: subStatus,
      ),
      ...current.timeline,
    ]);
  }

  static ServiceOrderTimelineEvent event({
    required String id,
    required String title,
    required String description,
    required String actor,
    ServiceOrderSubStatus? subStatus,
  }) {
    return ServiceOrderTimelineEvent(
      id: id,
      title: title,
      description: description,
      timestampLabel: 'Baru saja',
      actor: actor,
      subStatus: subStatus,
    );
  }
}
