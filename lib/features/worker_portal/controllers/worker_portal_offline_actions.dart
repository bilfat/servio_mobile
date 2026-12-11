part of 'worker_portal_controller.dart';

/// Synchronous offline 05B transitions, rework helpers & legacy SOP actions.
extension WorkerPortalOfflineActions on WorkerPortalController {
  ServiceOrderModel? acceptAssignment(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.acceptAssignment);

  ServiceOrderModel? rejectAssignment(String jobId, {required String reason}) =>
      _mutateOrder(
        jobId,
        (c) => WorkerOrderTransitions.rejectAssignment(c, reason: reason),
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
    (c) => WorkerOrderTransitions.submitDiagnosis(
      c,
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
        (c) => WorkerOrderTransitions.recordInPersonConsent(c, notes: notes),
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
  }) => _mutateOrder(
    jobId,
    (c) => WorkerOrderTransitions.finishExecution(
      c,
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

  ServiceOrderModel? closeVisit(String jobId) =>
      _mutateOrder(jobId, WorkerOrderTransitions.closeVisit);

  ServiceOrderModel? reportPaymentIssue(
    String jobId, {
    required String issueKind,
    required String description,
  }) => _mutateOrder(
    jobId,
    (c) => WorkerOrderTransitions.reportPaymentIssue(
      c,
      issueKind: issueKind,
      description: description,
    ),
  );

  WorkerWarrantyReworkModel? advanceRework(String reworkId) {
    final idx = _reworks.indexWhere((r) => r.id == reworkId);
    if (idx < 0) return null;
    final nextStatus = switch (_reworks[idx].status) {
      WorkerReworkStatus.assigned => WorkerReworkStatus.accepted,
      WorkerReworkStatus.accepted => WorkerReworkStatus.otw,
      WorkerReworkStatus.otw => WorkerReworkStatus.inProgress,
      WorkerReworkStatus.inProgress || WorkerReworkStatus.done => null,
    };
    if (nextStatus == null) return null;
    final updated = _reworks[idx].copyWith(status: nextStatus);
    _reworks[idx] = updated;
    _safeNotify();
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
    _safeNotify();
    return updated;
  }

  bool isJobReadyConfirmed(String jobId) =>
      _readyConfirmedJobIds.contains(jobId.trim());

  void markJobReady(String jobId) {
    _readyConfirmedJobIds.add(jobId.trim());
    _safeNotify();
  }

  List<WorkerLegacySopStep> sopStepsForJob(String jobId) {
    final key = jobId.trim();
    final completed =
        findJobById(key)?.mainStatus == ServiceOrderMainStatus.completed;
    return UnmodifiableListView(
      _legacySopStepsByJob[key] ??=
          WorkerPortalRemoteSync.defaultLegacySopSteps(completed: completed),
    );
  }

  void toggleSopStep(String jobId, String stepId) {
    final key = jobId.trim();
    final completed =
        findJobById(key)?.mainStatus == ServiceOrderMainStatus.completed;
    final steps = _legacySopStepsByJob[key] ??=
        WorkerPortalRemoteSync.defaultLegacySopSteps(completed: completed);
    final idx = steps.indexWhere((s) => s.id == stepId);
    if (idx < 0) return;
    steps[idx] = steps[idx].copyWith(isCompleted: !steps[idx].isCompleted);
    _safeNotify();
  }

  bool reportGeneralFieldIssue(
    String jobId, {
    required String issueKind,
    required String description,
  }) {
    final kind = issueKind.trim();
    final desc = description.trim();
    if (kind.isEmpty || desc.length < 5) return false;
    final updated = _mutateOrder(jobId, (c) {
      return c.copyWith(
        timeline: ServiceOrderTransitions.prependEvent(
          c,
          title: 'Kendala Lapangan: $kind',
          description: desc,
          actor: 'WORKER',
          subStatus: c.subStatus,
        ),
      );
    });
    if (updated == null) return false;
    _fieldIssuesByJob[updated.id] = WorkerFieldIssueNote(
      issueKind: kind,
      description: desc,
      reportedAtLabel:
          '${WorkerPortalRemoteSync.formatWibTime(DateTime.now())} WIB',
    );
    _safeNotify();
    return true;
  }

  WorkerFieldIssueNote? fieldIssueForJob(String jobId) =>
      _fieldIssuesByJob[findJobById(jobId)?.id ?? jobId.trim()];

  ServiceOrderModel? reportTripDelay(
    String jobId, {
    required int delayMinutes,
    String reason = '',
  }) => _mutateOrder(
    jobId,
    (c) => WorkerOrderTransitions.reportTripDelay(
      c,
      delayMinutes: delayMinutes,
      reason: reason,
    ),
  );

  WorkerLegacyDecisionSnapshot decisionSnapshotForJob(String jobId) =>
      _legacyDecisionsByJob[findJobById(jobId)?.id ?? jobId.trim()] ??
      const WorkerLegacyDecisionSnapshot();

  void saveLegacyDecision(
    String jobId,
    WorkerLegacyDecisionSnapshot snapshot, {
    String? timelineTitle,
    String? timelineDescription,
  }) {
    final key = findJobById(jobId)?.id ?? jobId.trim();
    _legacyDecisionsByJob[key] = snapshot;
    if (timelineTitle != null && timelineTitle.trim().isNotEmpty) {
      final mutated = _mutateOrder(jobId, (c) {
        return c.copyWith(
          timeline: ServiceOrderTransitions.prependEvent(
            c,
            title: timelineTitle.trim(),
            description: timelineDescription?.trim() ?? '',
            actor: 'WORKER',
            subStatus: c.subStatus,
          ),
        );
      });
      if (mutated != null) return;
    }
    _safeNotify();
  }

  ServiceOrderModel? confirmFollowUpDraft(
    String sourceJobId, {
    required String dateLabel,
    required String timeSlot,
  }) {
    return _mutateOrder(sourceJobId, (c) {
      final event = ServiceOrderTimelineEvent(
        id: 'tl-followup-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Jadwal Lanjutan Bebas Survei (Rp 0) Diajukan',
        description:
            'Kunjungan lanjutan dijadwalkan pada $dateLabel ($timeSlot) tanpa biaya diagnosa ulang.',
        timestampLabel:
            '${WorkerPortalRemoteSync.formatWibTime(DateTime.now())} WIB',
        actor: c.workerName ?? 'Teknisi',
        subStatus: c.subStatus,
      );
      return c.copyWith(timeline: [...c.timeline, event]);
    });
  }
}
