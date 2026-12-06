import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';

/// Pure state-transition helpers for `05B` [ServiceOrderModel] lifecycle operations.
class ServiceOrderTransitions {
  const ServiceOrderTransitions._();

  static ServiceOrderModel buildNewBooking({
    required int sequence,
    required String serviceId,
    required String serviceTitle,
    required String providerId,
    required String providerName,
    required String brand,
    required String issueDetails,
    required List<String> attachmentNames,
    required String addressStreet,
    required String addressNotes,
    required String cityCode,
    required String cityLabel,
    required String scheduleMode,
    required String scheduledDateLabel,
    required String scheduledTimeLabel,
    required int surveyFee,
    required int platformFee,
    ServicePaymentMethod? paymentMethod,
    required bool markSurveyPaid,
  }) {
    final orderId = 'ord-$sequence';
    final orderNumber = '#SRV-2026-$sequence';
    final needsSurveyPayment = surveyFee > 0 && !markSurveyPaid;
    final mainStatus = needsSurveyPayment
        ? ServiceOrderMainStatus.pendingPayment
        : ServiceOrderMainStatus.scheduled;
    final subStatus = needsSurveyPayment
        ? ServiceOrderSubStatus.diagnosisPending
        : ServiceOrderSubStatus.unassigned;

    return ServiceOrderModel(
      id: orderId,
      orderNumber: orderNumber,
      mainStatus: mainStatus,
      subStatus: subStatus,
      serviceId: serviceId,
      serviceTitle: serviceTitle,
      providerId: providerId,
      providerName: providerName,
      brand: brand.trim(),
      issueDetails: issueDetails.trim(),
      attachmentNames: List<String>.unmodifiable(attachmentNames),
      addressStreet: addressStreet.trim(),
      addressNotes: addressNotes.trim(),
      cityCode: cityCode,
      cityLabel: cityLabel,
      scheduleMode: scheduleMode,
      scheduledDateLabel: scheduledDateLabel,
      scheduledTimeLabel: scheduledTimeLabel,
      surveyFee: surveyFee,
      platformFee: platformFee,
      paymentMethod: paymentMethod,
      isSurveyPaid: !needsSurveyPayment,
      paymentDeadline: needsSurveyPayment
          ? DateTime.now().add(const Duration(minutes: 30))
          : null,
      timeline: [
        event(
          id: 'tl-$sequence-1',
          title: needsSurveyPayment
              ? 'Pesanan Dibuat (Menunggu Bayar Survei)'
              : 'Pesanan Dibuat & Diteruskan ke Mitra',
          description: needsSurveyPayment
              ? 'Silakan selesaikan biaya survei untuk menjadwalkan teknisi.'
              : 'Mitra $providerName sedang menugaskan teknisi terbaik.',
          actor: 'Customer',
          subStatus: subStatus,
        ),
      ],
    );
  }

  static ServiceOrderModel applyPayment(
    ServiceOrderModel current, {
    required ServicePaymentMethod method,
  }) {
    final isSurveyPayment =
        current.subStatus == ServiceOrderSubStatus.diagnosisPending ||
        (!current.isSurveyPaid && current.diagnosis == null);

    if (isSurveyPayment) {
      return current.copyWith(
        isSurveyPaid: true,
        paymentMethod: method,
        mainStatus: ServiceOrderMainStatus.scheduled,
        subStatus: ServiceOrderSubStatus.unassigned,
        timeline: [
          event(
            id: 'tl-${current.id}-${current.timeline.length + 1}',
            title: 'Pembayaran Survei Berhasil (${method.code})',
            description:
                'Pesanan diteruskan ke ${current.providerName} untuk penugasan teknisi.',
            actor: 'Customer',
            subStatus: ServiceOrderSubStatus.unassigned,
          ),
          ...current.timeline,
        ],
      );
    }

    return current.copyWith(
      isExecutionPaid: true,
      paymentMethod: method,
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.priceApproved,
      timeline: [
        event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Pembayaran Pengerjaan Lunas (${method.code})',
          description:
              'Dana diamankan di Escrow Servio. Teknisi segera memulai pengerjaan.',
          actor: 'Customer',
          subStatus: ServiceOrderSubStatus.priceApproved,
        ),
        ...current.timeline,
      ],
    );
  }

  static ServiceOrderModel applyDiagnosisApproval(ServiceOrderModel current) {
    if (current.diagnosis == null) return current;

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
      timeline: [
        event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Diagnosa & Rincian Biaya Disetujui',
          description: requiresPayment
              ? 'Menunggu pelunasan sisa biaya pengerjaan.'
              : 'Biaya disetujui dan siap dikerjakan teknisi.',
          actor: 'Customer',
          subStatus: nextSub,
        ),
        ...current.timeline,
      ],
    );
  }

  static ServiceOrderModel applyDiagnosisRejection(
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

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.cancelled,
      subStatus: ServiceOrderSubStatus.cancelledPriceRejected,
      diagnosis: current.diagnosis?.copyWith(rejectReason: trimmed),
      cancelReason: trimmed,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: [
        event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Diagnosa & Biaya Ditolak Pelanggan',
          description: 'Alasan: $trimmed',
          actor: 'Customer',
          subStatus: ServiceOrderSubStatus.cancelledPriceRejected,
        ),
        ...current.timeline,
      ],
    );
  }

  static ServiceOrderModel applySparepartSources(
    ServiceOrderModel current,
    List<ServiceOrderSparepartItem> updatedParts,
  ) {
    final diagnosis = current.diagnosis;
    if (diagnosis == null) return current;

    final nextVersion = diagnosis.version + 1;
    return current.copyWith(
      diagnosis: diagnosis.copyWith(
        version: nextVersion,
        spareparts: List<ServiceOrderSparepartItem>.unmodifiable(updatedParts),
      ),
      timeline: [
        event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Sumber Sparepart Diperbarui (v$nextVersion)',
          description:
              'Total biaya pengerjaan diperbarui sesuai pilihan sumber sparepart.',
          actor: 'Customer',
          subStatus: current.subStatus,
        ),
        ...current.timeline,
      ],
    );
  }

  static ServiceOrderModel applyCompletion(ServiceOrderModel current) {
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.completed,
      subStatus: ServiceOrderSubStatus.completedNormal,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: [
        event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Penyelesaian Dikonfirmasi & Dana Escrow Dilepas',
          description:
              'Dana layanan dilepas ke ${current.providerName} dan garansi digital aktif.',
          actor: 'Customer',
          subStatus: ServiceOrderSubStatus.completedNormal,
        ),
        ...current.timeline,
      ],
    );
  }

  static ServiceOrderModel applyCancellation(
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
      timeline: [
        event(
          id: 'tl-${current.id}-${current.timeline.length + 1}',
          title: 'Pesanan Dibatalkan Pelanggan',
          description: 'Alasan: $trimmed',
          actor: 'Customer',
          subStatus: nextSub,
        ),
        ...current.timeline,
      ],
    );
  }

  static ServiceOrderModel buildFollowUpBooking({
    required int sequence,
    required ServiceOrderModel source,
    required String dateLabel,
    required String timeSlot,
  }) {
    return ServiceOrderModel(
      id: 'ord-$sequence',
      orderNumber: '#SRV-2026-$sequence',
      mainStatus: ServiceOrderMainStatus.scheduled,
      subStatus: ServiceOrderSubStatus.unassigned,
      serviceId: source.serviceId,
      serviceTitle: source.serviceTitle,
      providerId: source.providerId,
      providerName: source.providerName,
      brand: source.brand,
      issueDetails: source.issueDetails,
      attachmentNames: source.attachmentNames,
      addressStreet: source.addressStreet,
      addressNotes: source.addressNotes,
      cityCode: source.cityCode,
      cityLabel: source.cityLabel,
      scheduleMode: 'NANTI',
      scheduledDateLabel: dateLabel.trim(),
      scheduledTimeLabel: timeSlot.trim(),
      surveyFee: 0,
      isSurveyPaid: true,
      warrantyDays: source.warrantyDays,
      rebookFromOrderId: source.id,
      timeline: [
        event(
          id: 'tl-$sequence-1',
          title: 'Booking Lanjutan Bebas Survei (Rp 0)',
          description:
              'Dibuat dari ${source.orderNumber} untuk jadwal $dateLabel pukul $timeSlot.',
          actor: 'Customer',
          subStatus: ServiceOrderSubStatus.unassigned,
        ),
      ],
    );
  }

  static ServiceOrderModel applyTrackingAdvance(ServiceOrderModel current) {
    return switch (current.trackingStatus) {
      TrackingStatus.inactive => current.copyWith(
        trackingActive: true,
        trackingStatus: TrackingStatus.departed,
        trackingEtaMinutes: 15,
        trackingDistanceKm: 4.2,
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerOtw,
      ),
      TrackingStatus.departed => current.copyWith(
        trackingActive: true,
        trackingStatus: TrackingStatus.nearby,
        trackingEtaMinutes: 3,
        trackingDistanceKm: 0.6,
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerOtw,
      ),
      TrackingStatus.nearby || TrackingStatus.arrived => current.copyWith(
        trackingActive: true,
        trackingStatus: TrackingStatus.arrived,
        trackingEtaMinutes: 0,
        trackingDistanceKm: 0.0,
        mainStatus: ServiceOrderMainStatus.inProgress,
        subStatus: ServiceOrderSubStatus.workerArrived,
      ),
    };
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
