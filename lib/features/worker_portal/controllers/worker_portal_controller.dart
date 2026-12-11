import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:servio_mobile/data/mock/mock_worker_portal.dart';
import 'package:servio_mobile/features/service_orders/controllers/service_order_transitions.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_enums.dart';
import 'package:servio_mobile/features/service_orders/models/service_order_models.dart';
import 'package:servio_mobile/features/worker_portal/controllers/worker_order_transitions.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_enums.dart';
import 'package:servio_mobile/features/worker_portal/models/worker_portal_models.dart';

/// Central Worker Portal state manager (`WORK-01`–`WORK-05`).
class WorkerPortalController extends ChangeNotifier {
  WorkerPortalController({List<ServiceOrderModel>? initialOrders})
    : _orders = List<ServiceOrderModel>.of(
        initialOrders ?? MockWorkerPortal.createInitialWorkerOrders(),
      ),
      _reworks = List<WorkerWarrantyReworkModel>.of(
        MockWorkerPortal.createInitialReworkJobs(),
      );

  bool _isOnline = true;
  bool _isAvailable = true;
  String? _avatarLabel;
  List<ServiceOrderModel> _orders;
  List<WorkerWarrantyReworkModel> _reworks;
  final Set<String> _readyConfirmedJobIds = <String>{};
  final Map<String, List<WorkerLegacySopStep>> _legacySopStepsByJob =
      <String, List<WorkerLegacySopStep>>{};
  final Map<String, WorkerFieldIssueNote> _fieldIssuesByJob =
      <String, WorkerFieldIssueNote>{};
  final Map<String, WorkerLegacyDecisionSnapshot> _legacyDecisionsByJob =
      <String, WorkerLegacyDecisionSnapshot>{};
  DateTime _lastSyncedAt = DateTime.now();
  String _lastSyncLabel = 'Baru saja';
  WorkerOperationalAlertState _operationalAlert =
      const WorkerOperationalAlertState();

  WorkerGpsTelemetryState _gpsTelemetry = const WorkerGpsTelemetryState(
    isActive: true,
    coordinateLabel: '-6.261493, 106.810600 (Kemang, Jaksel)',
    accuracyMeters: 12,
    lastUpdatedLabel: 'Baru saja',
    statusCode: 'TRACKING_ACTIVE',
    sharedWithOrgName: 'PT Servio Mandiri Teknik',
  );

  bool get isOnline => _isOnline;
  bool get isAvailable => _isAvailable;
  String? get avatarLabel => _avatarLabel;
  DateTime get lastSyncedAt => _lastSyncedAt;
  String get lastSyncLabel => _lastSyncLabel;
  WorkerOperationalAlertState get operationalAlert => _operationalAlert;
  String? get lastCheckInLabel => _operationalAlert.lastCheckInLabel;
  bool get isCheckedIn => _operationalAlert.isCheckedIn;
  WorkerGpsTelemetryState get gpsTelemetry => _gpsTelemetry;
  List<ServiceOrderModel> get orders => UnmodifiableListView(_orders);
  List<WorkerWarrantyReworkModel> get reworks => UnmodifiableListView(_reworks);

  /// Active KPI orders (`ongoing`).
  List<ServiceOrderModel> get ongoingOrders =>
      jobsForTab(WorkerJobTab.ongoing);

  List<ServiceOrderModel> get todayOrders =>
      jobsForTab(WorkerJobTab.today);

  List<ServiceOrderModel> get futureOrders =>
      jobsForTab(WorkerJobTab.scheduled);

  int get completedMonthCount =>
      jobsForTab(WorkerJobTab.completed).length + 17;

  int get fullRepairCompletedCount => completedMonthCount - 3;
  int get diagnosisOnlyCompletedCount => 3;

  int get pendingBadgeCount =>
      jobsForTab(WorkerJobTab.incoming).length +
      reworksForTab(WorkerJobTab.incoming).length;

  /// Highest-priority hero active order for Dashboard Tab 1 (`WORK-01`).
  ServiceOrderModel? get heroActiveJob {
    final ongoing = ongoingOrders;
    if (ongoing.isNotEmpty) return ongoing.first;
    final today = todayOrders;
    if (today.isNotEmpty) return today.first;
    final incoming = jobsForTab(WorkerJobTab.incoming);
    if (incoming.isNotEmpty) return incoming.first;
    return null;
  }

  List<ServiceOrderModel> jobsForTab(WorkerJobTab tab) {
    return UnmodifiableListView(_orders.where((o) => _matchesTab(o, tab)));
  }

  List<WorkerWarrantyReworkModel> reworksForTab(WorkerJobTab tab) {
    return UnmodifiableListView(
      _reworks.where((r) => switch (r.status) {
        WorkerReworkStatus.assigned => tab == WorkerJobTab.incoming,
        WorkerReworkStatus.accepted =>
          r.isScheduledToday
              ? tab == WorkerJobTab.today
              : tab == WorkerJobTab.scheduled,
        WorkerReworkStatus.otw ||
        WorkerReworkStatus.inProgress => tab == WorkerJobTab.ongoing,
        WorkerReworkStatus.done => tab == WorkerJobTab.completed,
      }),
    );
  }

  List<ServiceOrderModel> filteredSchedule(
    WorkerScheduleFilter filter, {
    String query = '',
  }) {
    final q = query.trim().toLowerCase();
    final scoped = _orders.where((o) => switch (filter) {
      WorkerScheduleFilter.all => true,
      WorkerScheduleFilter.ongoing => _matchesTab(o, WorkerJobTab.ongoing),
      WorkerScheduleFilter.today => _matchesTab(o, WorkerJobTab.today),
      WorkerScheduleFilter.future => _matchesTab(o, WorkerJobTab.scheduled),
      WorkerScheduleFilter.completed => _matchesTab(o, WorkerJobTab.completed),
    });
    if (q.isEmpty) return UnmodifiableListView(scoped.toList());
    return UnmodifiableListView(
      scoped
          .where(
            (o) =>
                o.id.toLowerCase().contains(q) ||
                o.orderNumber.toLowerCase().contains(q) ||
                o.serviceTitle.toLowerCase().contains(q) ||
                (o.customerName?.toLowerCase().contains(q) ?? false) ||
                o.cityLabel.toLowerCase().contains(q) ||
                o.addressStreet.toLowerCase().contains(q) ||
                o.brand.toLowerCase().contains(q),
          )
          .toList(),
    );
  }

  /// Finds a regular service order by id or orderNumber.
  ServiceOrderModel? findJobById(String jobId) {
    final normalized = jobId.trim();
    for (final order in _orders) {
      if (order.id == normalized ||
          order.orderNumber == normalized ||
          order.orderNumber.replaceFirst('#', '') == normalized) {
        return order;
      }
    }
    return null;
  }

  /// Finds a Rp 0 warranty rework job by [reworkId] or [caseNumber].
  WorkerWarrantyReworkModel? findReworkById(String reworkId) {
    final normalized = reworkId.trim();
    for (final rework in _reworks) {
      if (rework.id == normalized ||
          rework.caseNumber == normalized ||
          rework.caseNumber.replaceFirst('#', '') == normalized) {
        return rework;
      }
    }
    return null;
  }

  static const String readinessPrefKey = 'servio_worker_readiness';

  Future<void> loadReadinessPreference() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getBool(readinessPrefKey);
    if (saved == null || saved == _isOnline) return;
    _isOnline = saved;
    _isAvailable = saved;
    notifyListeners();
  }

  void toggleReadiness() => _setReadiness(!_isOnline);

  void toggleAvailability() => _setReadiness(!_isAvailable);

  void _setReadiness(bool next) {
    _isOnline = next;
    _isAvailable = next;
    notifyListeners();
    SharedPreferences.getInstance().then(
      (prefs) => prefs.setBool(readinessPrefKey, next),
    );
  }

  /// Refreshes local job queue state and records the latest sync timestamp.
  Future<void> refreshJobs() async {
    _orders = List<ServiceOrderModel>.of(_orders);
    _reworks = List<WorkerWarrantyReworkModel>.of(_reworks);
    _lastSyncedAt = DateTime.now();
    _lastSyncLabel = '${_formatWibTime(_lastSyncedAt)} WIB';
    notifyListeners();
  }

  /// Records technician operational shift check-in at current location.
  void checkIn({String locationLabel = 'Kemang, Jakarta Selatan'}) {
    final now = DateTime.now();
    _operationalAlert = _operationalAlert.copyWith(
      lastCheckInLabel: 'Check-in ${_formatWibTime(now)} WIB · $locationLabel',
    );
    notifyListeners();
  }

  String _formatWibTime(DateTime dt) {
    final wib = dt.toUtc().add(const Duration(hours: 7));
    final h = wib.hour.toString().padLeft(2, '0');
    final m = wib.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void toggleGpsTracking() {
    final next = !_gpsTelemetry.isActive;
    _gpsTelemetry = _gpsTelemetry.copyWith(
      isActive: next,
      lastUpdatedLabel: next ? 'Baru saja (Sinkron)' : 'Dihentikan manual',
      statusCode: next ? 'TRACKING_ACTIVE' : 'TRACKING_OFF',
    );
    notifyListeners();
  }

  void setGpsTrackingStatus(String statusCode) {
    final normalized = statusCode.trim().toUpperCase();
    final active = normalized == 'TRACKING_ACTIVE';
    _gpsTelemetry = _gpsTelemetry.copyWith(
      isActive: active,
      lastUpdatedLabel: 'Baru saja',
      statusCode: normalized,
    );
    notifyListeners();
  }

  String get workshopScheduleLabel => _isAvailable
      ? 'Sen–Sab, 08:30–17:00 WIB (Aktif)'
      : 'Sen–Sab · Sedang Jeda Tugas';

  double get workerRatingScore => 4.9;

  void updateAvatar(String label) {
    _avatarLabel = label;
    notifyListeners();
  }

  void removeAvatar() {
    _avatarLabel = null;
    notifyListeners();
  }

  ServiceOrderModel? acceptAssignment(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.acceptAssignment);

  ServiceOrderModel? rejectAssignment(String jobId, {required String reason}) =>
      _mutateOrder(
        jobId,
        (current) => WorkerOrderTransitions.rejectAssignment(current, reason: reason),
      );

  ServiceOrderModel? startTrip(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.startTrip);

  ServiceOrderModel? arriveAtLocation(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.arriveAtLocation);

  ServiceOrderModel? beginDiagnosis(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.beginDiagnosis);

  ServiceOrderModel? submitDiagnosis(
    String jobId, {
    required String findings,
    String rootCause = '',
    List<String> recommendedActions = const <String>[],
    List<String> damagePhotoLabels = const <String>[],
    required List<ServiceOrderWorkItem> workItems,
    required List<ServiceOrderSparepartItem> spareparts,
    required bool inPersonApproved,
  }) => _mutateOrder(
    jobId,
    (current) => WorkerOrderTransitions.submitDiagnosis(
      current,
      findings: findings,
      rootCause: rootCause,
      recommendedActions: recommendedActions,
      damagePhotoLabels: damagePhotoLabels,
      workItems: workItems,
      spareparts: spareparts,
      inPersonApproved: inPersonApproved,
    ),
  );

  ServiceOrderModel? recordInPersonConsent(String jobId, {String notes = ''}) =>
      _mutateOrder(
        jobId,
        (current) => WorkerOrderTransitions.recordInPersonConsent(current, notes: notes),
      );

  ServiceOrderModel? startExecution(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.startExecution);

  ServiceOrderModel? finishExecution(
    String jobId, {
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
    return _mutateOrder(
      jobId,
      (current) => WorkerOrderTransitions.finishExecution(
        current,
        beforePhotos: beforePhotos,
        afterPhotos: afterPhotos,
        workSummary: workSummary,
        testResults: testResults,
        notes: notes,
        voltage: voltage,
        currentAmpere: currentAmpere,
        freonPsi: freonPsi,
        outputTemp: outputTemp,
      ),
    );
  }

  ServiceOrderModel? closeVisit(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.closeVisit);

  ServiceOrderModel? reportPaymentIssue(
    String jobId, {
    required String issueKind,
    required String description,
  }) => _mutateOrder(
    jobId,
    (current) => WorkerOrderTransitions.reportPaymentIssue(
      current,
      issueKind: issueKind,
      description: description,
    ),
  );

  WorkerWarrantyReworkModel? advanceRework(String reworkId) {
    final idx = _reworks.indexWhere((r) => r.id == reworkId);
    if (idx < 0) return null;
    final current = _reworks[idx];
    final nextStatus = switch (current.status) {
      WorkerReworkStatus.assigned => WorkerReworkStatus.accepted,
      WorkerReworkStatus.accepted => WorkerReworkStatus.otw,
      WorkerReworkStatus.otw => WorkerReworkStatus.inProgress,
      WorkerReworkStatus.inProgress || WorkerReworkStatus.done => null,
    };
    if (nextStatus == null) return null;
    final updated = current.copyWith(status: nextStatus);
    _reworks[idx] = updated;
    notifyListeners();
    return updated;
  }

  WorkerWarrantyReworkModel? completeRework(
    String reworkId, {
    String? completionPhoto,
    required String completionNote,
  }) {
    final trimmed = completionNote.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(
        completionNote,
        'completionNote',
        'Catatan penyelesaian garansi wajib diisi.',
      );
    }
    final idx = _reworks.indexWhere((r) => r.id == reworkId);
    if (idx < 0) return null;
    final updated = _reworks[idx].copyWith(
      status: WorkerReworkStatus.done,
      claimMainStatus: 'COMPLETED',
      completionPhoto: completionPhoto,
      completionNote: trimmed,
    );
    _reworks[idx] = updated;
    notifyListeners();
    return updated;
  }

  bool isJobReadyConfirmed(String jobId) =>
      _readyConfirmedJobIds.contains(jobId.trim());

  void markJobReady(String jobId) {
    _readyConfirmedJobIds.add(jobId.trim());
    notifyListeners();
  }

  List<WorkerLegacySopStep> sopStepsForJob(String jobId) {
    final key = jobId.trim();
    return UnmodifiableListView(
      _legacySopStepsByJob[key] ??= _defaultLegacySopSteps(key),
    );
  }

  void toggleSopStep(String jobId, String stepId) {
    final key = jobId.trim();
    final steps = _legacySopStepsByJob[key] ??= _defaultLegacySopSteps(key);
    final idx = steps.indexWhere((s) => s.id == stepId);
    if (idx < 0) return;
    steps[idx] = steps[idx].copyWith(isCompleted: !steps[idx].isCompleted);
    notifyListeners();
  }

  List<WorkerLegacySopStep> _defaultLegacySopSteps(String jobId) {
    final completed = findJobById(jobId)?.mainStatus ==
        ServiceOrderMainStatus.completed;
    return [
      WorkerLegacySopStep(
        id: 'sop-1',
        title: 'Verifikasi Tegangan, MCB & APD Kerja',
        description:
            'Pastikan sarung tangan isolasi terpasang dan sumber listrik unit aman sebelum pembongkaran.',
        requiresPhoto: false,
        isCompleted: completed,
      ),
      WorkerLegacySopStep(
        id: 'sop-2',
        title: 'Inspeksi Fisik & Dokumentasi Kondisi Awal',
        description:
            'Ambil foto kondisi unit sebelum pengerjaan serta catat temuan komponen utama.',
        requiresPhoto: true,
        isCompleted: completed,
      ),
      WorkerLegacySopStep(
        id: 'sop-3',
        title: 'Eksekusi Perbaikan / Penggantian Komponen',
        description:
            'Laksanakan tindakan perbaikan dan pemasangan suku cadang sesuai standar pabrikan.',
        requiresPhoto: true,
        isCompleted: completed,
      ),
      WorkerLegacySopStep(
        id: 'sop-4',
        title: 'Pengujian Fungsi, Kebersihan Area & Serah Terima',
        description:
            'Pastikan parameter suhu/arus stabil dan area kerja pelanggan bersih kembali.',
        requiresPhoto: true,
        isCompleted: completed,
      ),
    ];
  }

  /// Reports a general field issue from any stage without altering `subStatus` or `trackingActive`.
  bool reportGeneralFieldIssue(
    String jobId, {
    required String issueKind,
    required String description,
  }) {
    final kind = issueKind.trim();
    final desc = description.trim();
    if (kind.isEmpty || desc.length < 5) return false;
    final updated = _mutateOrder(jobId, (current) {
      return current.copyWith(
        timeline: ServiceOrderTransitions.prependEvent(
          current,
          title: 'Kendala Lapangan: $kind',
          description: desc,
          actor: 'WORKER',
          subStatus: current.subStatus,
        ),
      );
    });
    if (updated == null) return false;
    _fieldIssuesByJob[updated.id] = WorkerFieldIssueNote(
      issueKind: kind,
      description: desc,
      reportedAtLabel: '${_formatWibTime(DateTime.now())} WIB',
    );
    notifyListeners();
    return true;
  }

  WorkerFieldIssueNote? fieldIssueForJob(String jobId) {
    final key = findJobById(jobId)?.id ?? jobId.trim();
    return _fieldIssuesByJob[key];
  }

  /// Reports trip delay in minutes, incrementing `trackingEtaMinutes` and adding a timeline event.
  ServiceOrderModel? reportTripDelay(
    String jobId, {
    required int delayMinutes,
  }) {
    if (delayMinutes <= 0) return null;
    return _mutateOrder(jobId, (current) {
      final baseEta = current.trackingEtaMinutes > 0
          ? current.trackingEtaMinutes
          : 15;
      final nextEta = baseEta + delayMinutes;
      return current.copyWith(
        trackingEtaMinutes: nextEta,
        trackingLastUpdatedLabel:
            '${_formatWibTime(DateTime.now())} WIB (+${delayMinutes}m)',
        timeline: ServiceOrderTransitions.prependEvent(
          current,
          title: 'Keterlambatan Dilaporkan (+$delayMinutes Menit)',
          description:
              'Estimasi waktu tiba diperbarui menjadi $nextEta menit.',
          actor: 'WORKER',
          subStatus: current.subStatus,
        ),
      );
    });
  }

  WorkerLegacyDecisionSnapshot decisionSnapshotForJob(String jobId) {
    final key = findJobById(jobId)?.id ?? jobId.trim();
    return _legacyDecisionsByJob[key] ??
        const WorkerLegacyDecisionSnapshot();
  }

  void saveLegacyDecision(
    String jobId,
    WorkerLegacyDecisionSnapshot snapshot, {
    String? timelineTitle,
    String? timelineDescription,
  }) {
    final key = findJobById(jobId)?.id ?? jobId.trim();
    _legacyDecisionsByJob[key] = snapshot;
    if (timelineTitle != null && timelineTitle.trim().isNotEmpty) {
      final mutated = _mutateOrder(jobId, (current) {
        return current.copyWith(
          timeline: ServiceOrderTransitions.prependEvent(
            current,
            title: timelineTitle.trim(),
            description: timelineDescription?.trim() ?? '',
            actor: 'WORKER',
            subStatus: current.subStatus,
          ),
        );
      });
      if (mutated != null) return;
    }
    notifyListeners();
  }

  /// Records follow-up booking confirmation from a `WorkerFollowUpDraftModel`.
  ServiceOrderModel? confirmFollowUpDraft(
    String sourceJobId, {
    required String dateLabel,
    required String timeSlot,
  }) {
    return _mutateOrder(sourceJobId, (current) {
      final event = ServiceOrderTimelineEvent(
        id: 'tl-followup-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Jadwal Lanjutan Bebas Survei (Rp 0) Diajukan',
        description:
            'Kunjungan lanjutan dijadwalkan pada $dateLabel ($timeSlot) tanpa biaya diagnosa ulang.',
        timestampLabel: '${_formatWibTime(DateTime.now())} WIB',
        actor: current.workerName ?? 'Teknisi',
        subStatus: current.subStatus,
      );
      return current.copyWith(
        timeline: [...current.timeline, event],
      );
    });
  }

  void resetForLogout() {
    _isOnline = true;
    _isAvailable = true;
    _avatarLabel = null;
    _orders = List<ServiceOrderModel>.of(
      MockWorkerPortal.createInitialWorkerOrders(),
    );
    _reworks = List<WorkerWarrantyReworkModel>.of(
      MockWorkerPortal.createInitialReworkJobs(),
    );
    _readyConfirmedJobIds.clear();
    _legacySopStepsByJob.clear();
    _fieldIssuesByJob.clear();
    _legacyDecisionsByJob.clear();
    _lastSyncedAt = DateTime.now();
    _lastSyncLabel = 'Baru saja';
    _operationalAlert = const WorkerOperationalAlertState();
    notifyListeners();
  }

  bool _matchesTab(ServiceOrderModel order, WorkerJobTab tab) {
    return WorkerOrderTransitions.resolveJobTab(order) == tab;
  }

  ServiceOrderModel? _mutateOrder(
    String jobId,
    ServiceOrderModel? Function(ServiceOrderModel current) transform,
  ) {
    final normalized = jobId.trim();
    final idx = _orders.indexWhere(
      (o) =>
          o.id == normalized ||
          o.orderNumber == normalized ||
          o.orderNumber.replaceFirst('#', '') == normalized,
    );
    if (idx < 0) return null;
    final updated = transform(_orders[idx]);
    if (updated == null) return null;
    _orders[idx] = updated;
    notifyListeners();
    return updated;
  }
}

