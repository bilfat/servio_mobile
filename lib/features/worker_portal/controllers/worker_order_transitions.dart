import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import '../models/worker_portal_enums.dart';

/// Pure `05B` Worker execution state transitions (`WORK-01`–`WORK-03`).
class WorkerOrderTransitions {
  const WorkerOrderTransitions._();

  static final RegExp _isoDatePattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})');

  /// Returns the current calendar date in `Asia/Jakarta` (`UTC+7`) at midnight.
  static DateTime todayJakarta({DateTime? now}) {
    final jakarta = (now ?? DateTime.now()).toUtc().add(
      const Duration(hours: 7),
    );
    return DateTime(jakarta.year, jakarta.month, jakarta.day);
  }

  /// Formats a [DateTime] as `YYYY-MM-DD`.
  static String formatIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Returns an `Asia/Jakarta` `YYYY-MM-DD` string shifted by [days].
  static String isoDateOffset(int days, {DateTime? now}) {
    return formatIsoDate(todayJakarta(now: now).add(Duration(days: days)));
  }

  /// Parses an ISO `YYYY-MM-DD` (or ISO timestamp) string into a date-only [DateTime].
  static DateTime? parseScheduleDate(String? raw) {
    if (raw == null) return null;
    final match = _isoDatePattern.firstMatch(raw.trim());
    if (match == null) return null;
    final year = int.tryParse(match.group(1)!);
    final month = int.tryParse(match.group(2)!);
    final day = int.tryParse(match.group(3)!);
    if (year == null || month == null || day == null) return null;
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final parsed = DateTime(year, month, day);
    if (parsed.year != year || parsed.month != month || parsed.day != day) {
      return null;
    }
    return parsed;
  }

  static bool isTodaySchedule(ServiceOrderModel order, {DateTime? now}) {
    final parsed = parseScheduleDate(order.scheduleIsoDate);
    if (parsed != null) {
      return parsed == todayJakarta(now: now);
    }
    final normalized = order.scheduledDateLabel.trim().toLowerCase();
    return normalized.contains('hari ini') || order.scheduleMode == 'SEKARANG';
  }

  static bool isOverdueSchedule(ServiceOrderModel order, {DateTime? now}) {
    if (order.subStatus.isTerminal ||
        order.mainStatus == ServiceOrderMainStatus.cancelled ||
        order.mainStatus == ServiceOrderMainStatus.completed) {
      return false;
    }
    final parsed = parseScheduleDate(order.scheduleIsoDate);
    if (parsed != null) {
      return parsed.isBefore(todayJakarta(now: now));
    }
    final normalized = order.scheduledDateLabel.trim().toLowerCase();
    return normalized.contains('kemarin') || normalized.contains('hari lalu');
  }

  static bool isFutureSchedule(ServiceOrderModel order, {DateTime? now}) {
    final parsed = parseScheduleDate(order.scheduleIsoDate);
    if (parsed != null) {
      return parsed.isAfter(todayJakarta(now: now));
    }
    final normalized = order.scheduledDateLabel.trim().toLowerCase();
    return normalized.contains('besok') || normalized.contains('des 2026');
  }

  static ServiceOrderModel? acceptAssignment(ServiceOrderModel current) {
    if (current.subStatus != ServiceOrderSubStatus.assignedPending) {
      return null;
    }
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.scheduled,
      subStatus: ServiceOrderSubStatus.workerAccepted,
      assignmentStatus: 'ACCEPTED',
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Penugasan Diterima Teknisi',
        description: '${current.workerName ?? 'Teknisi'} mengonfirmasi kesiapan tugas.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.workerAccepted,
      ),
    );
  }

  static ServiceOrderModel? rejectAssignment(
    ServiceOrderModel current, {
    required String reason,
  }) {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(reason, 'reason', 'Alasan penolakan wajib dipilih.');
    }
    if (current.subStatus != ServiceOrderSubStatus.assignedPending &&
        current.subStatus != ServiceOrderSubStatus.workerAccepted) {
      return null;
    }
    return current.copyWith(
      mainStatus: current.mainStatus,
      subStatus: ServiceOrderSubStatus.unassigned,
      assignmentStatus: 'REJECTED',
      cancelReason: trimmed,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Penugasan Ditolak Teknisi',
        description: 'Alasan: $trimmed. Pesanan dikembalikan ke antrean Provider.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.unassigned,
      ),
    );
  }

  static ServiceOrderModel? startTrip(ServiceOrderModel current) {
    if (current.subStatus != ServiceOrderSubStatus.workerAccepted) {
      return null;
    }
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.workerOtw,
      trackingActive: true,
      trackingStatus: TrackingStatus.departed,
      trackingEtaMinutes: 14,
      trackingDistanceKm: 3.2,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Teknisi Mulai Perjalanan (OTW)',
        description: 'Live tracking aktif menuju ${current.addressStreet}.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.workerOtw,
      ),
    );
  }

  static ServiceOrderModel? arriveAtLocation(ServiceOrderModel current) {
    if (current.subStatus != ServiceOrderSubStatus.workerOtw) {
      return null;
    }
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.workerArrived,
      trackingActive: true,
      trackingStatus: TrackingStatus.arrived,
      trackingEtaMinutes: 0,
      trackingDistanceKm: 0.0,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Teknisi Tiba di Lokasi',
        description: 'Check-in kedatangan tercatat, siap melakukan pemeriksaan awal.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.workerArrived,
      ),
    );
  }

  static ServiceOrderModel? beginDiagnosis(ServiceOrderModel current) {
    if (current.subStatus != ServiceOrderSubStatus.workerArrived) {
      return null;
    }
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.diagnosing,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Pemeriksaan Unit Dimulai',
        description: 'Teknisi sedang memeriksa kondisi unit & menyusun estimasi biaya.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.diagnosing,
      ),
    );
  }

  static ServiceOrderModel? submitDiagnosis(
    ServiceOrderModel current, {
    required String findings,
    String rootCause = '',
    List<String> recommendedActions = const <String>[],
    List<String> damagePhotoLabels = const <String>[],
    required List<ServiceOrderWorkItem> workItems,
    required List<ServiceOrderSparepartItem> spareparts,
    required bool inPersonApproved,
  }) {
    if (current.subStatus != ServiceOrderSubStatus.workerArrived &&
        current.subStatus != ServiceOrderSubStatus.diagnosing) {
      return null;
    }
    final cleanFindings = findings.trim().isEmpty
        ? 'Pemeriksaan unit selesai sesuai SOP Servio.'
        : findings.trim();
    final safeWorkItems = workItems.isEmpty
        ? const [
            ServiceOrderWorkItem(
              id: 'wrk-default',
              title: 'Jasa Perbaikan & Servis Standar',
              description: 'Pekerjaan standar teknisi bersertifikat.',
              price: 100000,
            ),
          ]
        : workItems;
    final sanitizedParts = spareparts
        .map(
          (p) => p.source == SparepartSource.customerOwn
              ? p.copyWith(baseUnitPrice: 0)
              : p,
        )
        .toList(growable: false);

    final nextVersion = (current.diagnosis?.version ?? 0) + 1;
    final diagnosis = ServiceOrderDiagnosis(
      version: nextVersion,
      findings: cleanFindings,
      rootCause: rootCause.trim(),
      recommendedActions: recommendedActions,
      damagePhotoLabels: damagePhotoLabels,
      workItems: List<ServiceOrderWorkItem>.unmodifiable(safeWorkItems),
      spareparts: List<ServiceOrderSparepartItem>.unmodifiable(sanitizedParts),
      workerName: current.workerName,
    );

    final nextSub = inPersonApproved
        ? ServiceOrderSubStatus.executing
        : ServiceOrderSubStatus.waitingCustomerConsent;

    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: nextSub,
      diagnosis: diagnosis,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: inPersonApproved
            ? 'Diagnosis & Persetujuan Langsung (v$nextVersion)'
            : 'Hasil Diagnosis Dikirim ke Pelanggan (v$nextVersion)',
        description: inPersonApproved
            ? 'Pelanggan menyetujui estimasi di lokasi; pengerjaan fisik dimulai.'
            : 'Menunggu persetujuan biaya oleh pelanggan di aplikasi.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: nextSub,
      ),
    );
  }

  static ServiceOrderModel? recordInPersonConsent(
    ServiceOrderModel current, {
    String notes = '',
  }) {
    if (current.subStatus != ServiceOrderSubStatus.waitingCustomerConsent) {
      return null;
    }
    final trimmed = notes.trim();
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.executing,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Persetujuan Lisan Tercatat & Pengerjaan Dimulai',
        description: trimmed.isEmpty
            ? 'Teknisi mencatat persetujuan tatap muka pelanggan di lokasi.'
            : 'Catatan persetujuan: $trimmed',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.executing,
      ),
    );
  }

  static ServiceOrderModel? startExecution(ServiceOrderModel current) {
    if (current.subStatus != ServiceOrderSubStatus.priceApproved &&
        current.subStatus != ServiceOrderSubStatus.inPersonConsentRecorded) {
      return null;
    }
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.executing,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Pengerjaan Fisik Dimulai',
        description: 'Teknisi mulai mengerjakan perbaikan sesuai rincian disetujui.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.executing,
      ),
    );
  }

  static ServiceOrderModel? finishExecution(
    ServiceOrderModel current, {
    required List<String> beforePhotos,
    required List<String> afterPhotos,
    required String workSummary,
    required String testResults,
    String notes = '',
    String voltage = '',
    String currentAmpere = '',
    String freonPsi = '',
    String outputTemp = '',
  }) {
    if (beforePhotos.isEmpty ||
        afterPhotos.isEmpty ||
        workSummary.trim().isEmpty ||
        testResults.trim().isEmpty) {
      throw ArgumentError(
        'Foto Before, Foto After, Ringkasan Kerja, dan Hasil Uji wajib diisi.',
      );
    }
    if (current.subStatus != ServiceOrderSubStatus.executing) {
      return null;
    }
    final isAlreadyPaid = current.isExecutionPaid || current.remainingExecutionPayable == 0;
    final nextMain = isAlreadyPaid
        ? ServiceOrderMainStatus.inProgress
        : ServiceOrderMainStatus.pendingPayment;
    final nextSub = isAlreadyPaid
        ? ServiceOrderSubStatus.waitingWorkerCloseVisit
        : ServiceOrderSubStatus.executionPending;

    final usedSpareparts = List<ServiceOrderSparepartItem>.unmodifiable(
      current.diagnosis?.spareparts ?? current.usedSpareparts,
    );

    final proof = ServiceOrderProof(
      summary: workSummary.trim(),
      testedParameters: [
        ProofTestedParameter(
          parameter: 'Hasil Uji Teknisi',
          value: testResults.trim(),
          standard: 'Sesuai SOP Servio',
        ),
        if (notes.trim().isNotEmpty)
          ProofTestedParameter(
            parameter: 'Catatan Lapangan',
            value: notes.trim(),
            standard: 'Info tambahan',
          ),
        if (voltage.trim().isNotEmpty)
          ProofTestedParameter(
            parameter: 'Tegangan',
            value: '${voltage.trim()} V',
            standard: '220 V ± 10%',
          ),
        if (currentAmpere.trim().isNotEmpty)
          ProofTestedParameter(
            parameter: 'Arus Listrik',
            value: '${currentAmpere.trim()} A',
            standard: 'Sesuai kapasitas unit',
          ),
        if (freonPsi.trim().isNotEmpty)
          ProofTestedParameter(
            parameter: 'Tekanan Freon',
            value: '${freonPsi.trim()} PSI',
            standard: 'Normal operasional',
          ),
        if (outputTemp.trim().isNotEmpty)
          ProofTestedParameter(
            parameter: 'Suhu Output',
            value: '${outputTemp.trim()} °C',
            standard: 'Dingin optimal',
          ),
      ],
      beforeLabels: List<String>.unmodifiable(beforePhotos),
      afterLabels: List<String>.unmodifiable(afterPhotos),
      sopChecked: const ['Dokumentasi Before–After lengkap', 'Uji hasil kerja tercatat'],
      status: ProofReviewStatus.pendingReview,
      usedSpareparts: usedSpareparts,
    );

    return current.copyWith(
      mainStatus: nextMain,
      subStatus: nextSub,
      proof: proof,
      usedSpareparts: usedSpareparts,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Pengerjaan Fisik & Bukti Selesai Diunggah',
        description: isAlreadyPaid
            ? 'Pelunasan terverifikasi PAID. Siap Akhiri Kunjungan.'
            : 'Tagihan pelunasan diterbitkan ke pelanggan.',
        actor: current.workerName ?? 'Teknisi',
        subStatus: nextSub,
      ),
    );
  }

  static ServiceOrderModel? closeVisit(ServiceOrderModel current) {
    final canClose = current.subStatus == ServiceOrderSubStatus.waitingWorkerCloseVisit ||
        (current.subStatus == ServiceOrderSubStatus.workFinished &&
            current.isExecutionPaid);
    if (!canClose) return null;
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.awaitingCustomerConfirmation,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Kunjungan Ditutup Teknisi',
        description: 'Menunggu konfirmasi akhir pelanggan (SLA auto-confirm 72 jam).',
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.awaitingCustomerConfirmation,
      ),
    );
  }

  static ServiceOrderModel? reportPaymentIssue(
    ServiceOrderModel current, {
    required String issueKind,
    required String description,
  }) {
    if (issueKind.trim().isEmpty || description.trim().length < 5) {
      throw ArgumentError(
        'Kategori kendala wajib dipilih dan deskripsi minimal 5 karakter.',
      );
    }
    if (current.subStatus != ServiceOrderSubStatus.executionPending &&
        current.subStatus != ServiceOrderSubStatus.paymentOverdue &&
        current.subStatus != ServiceOrderSubStatus.workFinished) {
      return null;
    }
    return current.copyWith(
      mainStatus: ServiceOrderMainStatus.inProgress,
      subStatus: ServiceOrderSubStatus.awaitingCustomerConfirmation,
      trackingActive: false,
      trackingStatus: TrackingStatus.inactive,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Kendala Dilaporkan: $issueKind',
        description: description.trim(),
        actor: current.workerName ?? 'Teknisi',
        subStatus: ServiceOrderSubStatus.awaitingCustomerConfirmation,
      ),
    );
  }

  /// Records trip delay in minutes & optional [reason], updating ETA and delay metadata.
  static ServiceOrderModel? reportTripDelay(
    ServiceOrderModel current, {
    required int delayMinutes,
    String reason = '',
    String? delayedAtLabel,
  }) {
    if (delayMinutes <= 0) return null;
    final baseEta = current.trackingEtaMinutes > 0
        ? current.trackingEtaMinutes
        : 15;
    final nextEta = baseEta + delayMinutes;
    final cleanReason = reason.trim();
    final wib = DateTime.now().toUtc().add(const Duration(hours: 7));
    final fallbackLabel =
        '${wib.hour.toString().padLeft(2, '0')}:${wib.minute.toString().padLeft(2, '0')} WIB';
    final resolvedDelayedAt = (delayedAtLabel?.trim().isNotEmpty ?? false)
        ? delayedAtLabel!.trim()
        : fallbackLabel;

    return current.copyWith(
      trackingEtaMinutes: nextEta,
      trackingLastUpdatedLabel: '$resolvedDelayedAt (+${delayMinutes}m)',
      delayMinutes: delayMinutes,
      delayReason: cleanReason.isNotEmpty ? cleanReason : current.delayReason,
      delayedAtLabel: resolvedDelayedAt,
      timeline: ServiceOrderTransitions.prependEvent(
        current,
        title: 'Keterlambatan Dilaporkan (+$delayMinutes Menit)',
        description: cleanReason.isNotEmpty
            ? 'Alasan: $cleanReason. Estimasi tiba diperbarui menjadi $nextEta menit.'
            : 'Estimasi waktu tiba diperbarui menjadi $nextEta menit.',
        actor: current.workerName ?? 'WORKER',
        subStatus: current.subStatus,
      ),
    );
  }

  /// Resolves the canonical Worker Jobs tab bucket for [order].
  static WorkerJobTab? resolveJobTab(ServiceOrderModel order) {
    final assignmentStatus = order.assignmentStatus?.trim().toUpperCase();
    if (order.mainStatus == ServiceOrderMainStatus.cancelled ||
        assignmentStatus == 'REJECTED' ||
        assignmentStatus == 'EXPIRED' ||
        assignmentStatus == 'SUPERSEDED') {
      return WorkerJobTab.history;
    }

    if (order.subStatus == ServiceOrderSubStatus.assignedPending) {
      return WorkerJobTab.incoming;
    }

    if (order.subStatus == ServiceOrderSubStatus.visitClosed ||
        order.subStatus == ServiceOrderSubStatus.awaitingCustomerConfirmation ||
        order.mainStatus == ServiceOrderMainStatus.completed) {
      return WorkerJobTab.completed;
    }

    if (order.subStatus == ServiceOrderSubStatus.diagnosisPending ||
        order.subStatus == ServiceOrderSubStatus.unassigned ||
        order.subStatus == ServiceOrderSubStatus.workerOtw ||
        order.subStatus == ServiceOrderSubStatus.workerArrived ||
        order.subStatus == ServiceOrderSubStatus.diagnosing ||
        order.subStatus == ServiceOrderSubStatus.waitingCustomerConsent ||
        order.subStatus == ServiceOrderSubStatus.inPersonConsentRecorded ||
        order.subStatus == ServiceOrderSubStatus.priceApproved ||
        order.subStatus == ServiceOrderSubStatus.executing ||
        order.subStatus == ServiceOrderSubStatus.workFinished ||
        order.subStatus == ServiceOrderSubStatus.executionPending ||
        order.subStatus == ServiceOrderSubStatus.paymentOverdue ||
        order.subStatus == ServiceOrderSubStatus.waitingWorkerCloseVisit) {
      return WorkerJobTab.ongoing;
    }

    if (order.subStatus == ServiceOrderSubStatus.rescheduleProposed) {
      return WorkerJobTab.scheduled;
    }

    if (order.subStatus == ServiceOrderSubStatus.workerAccepted) {
      if (isFutureSchedule(order)) {
        return WorkerJobTab.scheduled;
      }
      if (isTodaySchedule(order) || isOverdueSchedule(order)) {
        return WorkerJobTab.today;
      }
      return WorkerJobTab.today;
    }

    return null;
  }
}

