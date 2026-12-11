part of 'worker_portal_controller.dart';

/// Snapshot returned by [WorkerPortalRemoteSync.fetchSnapshot].
class WorkerRemoteSyncSnapshot {
  const WorkerRemoteSyncSnapshot({
    this.orders,
    this.reworks,
    this.availability,
    this.checkInOverview,
    this.gpsTelemetry,
    this.errorMessage,
  });

  final List<ServiceOrderModel>? orders;
  final List<WorkerWarrantyReworkModel>? reworks;
  final WorkerAvailabilitySnapshot? availability;
  final WorkerCheckInOverview? checkInOverview;
  final WorkerGpsTelemetryState? gpsTelemetry;
  final String? errorMessage;
}

/// Stateless remote-sync and payload helper supporting [WorkerPortalController].
class WorkerPortalRemoteSync {
  const WorkerPortalRemoteSync._();

  /// Formats [dt] into `HH:mm` in `Asia/Jakarta` (`UTC+7`).
  static String formatWibTime(DateTime dt) {
    final wib = dt.toUtc().add(const Duration(hours: 7));
    final h = wib.hour.toString().padLeft(2, '0');
    final m = wib.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Formats a [WorkerCheckInRecord] into the dashboard alert label.
  static String formatCheckInLabel(WorkerCheckInRecord record) {
    final ts = record.checkedInAt != null
        ? '${formatWibTime(record.checkedInAt!)} WIB'
        : 'Hari ini';
    final statusSuffix = record.isOnTime
        ? 'Tepat Waktu'
        : 'Terlambat ${record.lateMinutes} menit';
    final loc = record.locationLabel?.trim();
    if (loc != null && loc.isNotEmpty) {
      return 'Check-in $ts · $loc ($statusSuffix)';
    }
    return 'Check-in $ts · $statusSuffix';
  }

  /// Extracts a readable Indonesian error message from an exception.
  static String readableError(Object error, {required String fallback}) {
    if (error is ApiException && error.message.trim().isNotEmpty) {
      return error.message.trim();
    }
    if (error is ArgumentError && error.message != null) {
      return error.message.toString();
    }
    return fallback;
  }

  /// Fetches tasks, warranty jobs, availability, check-ins & GPS telemetry in parallel safely.
  static Future<WorkerRemoteSyncSnapshot> fetchSnapshot({
    OrderJasaApiService? orderJasaApi,
    WorkerIdentityApiService? workerIdentityApi,
    required String sharedWithOrgName,
  }) async {
    List<ServiceOrderModel>? orders;
    List<WorkerWarrantyReworkModel>? reworks;
    WorkerAvailabilitySnapshot? availability;
    WorkerCheckInOverview? checkInOverview;
    WorkerGpsTelemetryState? gpsTelemetry;
    String? criticalError;
    String? nonCriticalError;

    await Future.wait<void>([
      if (orderJasaApi != null)
        () async {
          try {
            orders = await orderJasaApi.fetchWorkerTasks();
          } catch (err) {
            criticalError ??= readableError(
              err,
              fallback: 'Gagal memuat daftar tugas teknisi.',
            );
          }
        }(),
      if (orderJasaApi != null)
        () async {
          try {
            reworks = await orderJasaApi.fetchWarrantyJobs();
          } catch (err) {
            nonCriticalError ??= readableError(
              err,
              fallback: 'Gagal memuat daftar tugas garansi.',
            );
          }
        }(),
      if (workerIdentityApi != null)
        () async {
          try {
            availability = await workerIdentityApi.fetchAvailability();
          } catch (err) {
            nonCriticalError ??= readableError(
              err,
              fallback: 'Gagal memuat status kesiapan teknisi.',
            );
          }
        }(),
      if (workerIdentityApi != null)
        () async {
          try {
            checkInOverview = await workerIdentityApi.fetchCheckIns();
          } catch (err) {
            nonCriticalError ??= readableError(
              err,
              fallback: 'Gagal memuat rekap check-in harian.',
            );
          }
        }(),
      if (workerIdentityApi != null)
        () async {
          try {
            gpsTelemetry = await workerIdentityApi.fetchLocation(
              sharedWithOrgName: sharedWithOrgName,
            );
          } catch (err) {
            nonCriticalError ??= readableError(
              err,
              fallback: 'Gagal memuat status lokasi GPS.',
            );
          }
        }(),
    ]);

    return WorkerRemoteSyncSnapshot(
      orders: orders,
      reworks: reworks,
      availability: availability,
      checkInOverview: checkInOverview,
      gpsTelemetry: gpsTelemetry,
      errorMessage: criticalError ??
          (orders == null && reworks == null && availability == null
              ? nonCriticalError
              : null),
    );
  }

  /// Performs GPS permission capture + `:8001/worker/check-in` submission.
  static Future<
    ({
      bool success,
      String message,
      WorkerCheckInRecord? record,
      WorkerCheckInOverview? overview,
      String? checkInLabel,
    })
  >
  submitRemoteCheckIn({
    required WorkerLocationSyncHelper locationHelper,
    required WorkerIdentityApiService workerIdentityApi,
    required WorkerCheckInOverview? previousOverview,
    String? locationLabel,
    String? notes,
  }) async {
    final gps = await locationHelper.ensurePermissionAndCaptureSample();
    if (gps.sample == null || gps.errorMessage != null) {
      final msg = gps.errorMessage ?? 'Lokasi GPS tidak tersedia.';
      return (
        success: false,
        message: msg,
        record: null,
        overview: null,
        checkInLabel: null,
      );
    }

    final res = await workerIdentityApi.submitCheckIn(
      latitude: gps.sample!.latitude,
      longitude: gps.sample!.longitude,
      accuracyMeters: gps.sample!.accuracyMeters,
      locationLabel: locationLabel,
      notes: notes,
    );

    final mergedItems = <WorkerCheckInRecord>[
      res.checkin,
      if (previousOverview != null)
        ...previousOverview.items.where((i) => i.id != res.checkin.id),
    ];
    final overview = WorkerCheckInOverview(
      todayCheckIn: res.checkin,
      scheduleRule:
          previousOverview?.scheduleRule ??
          const WorkerCheckInRule(
            expectedTime: '08:30',
            graceMinutes: 15,
            timezone: 'Asia/Jakarta',
          ),
      summary: res.summary,
      items: mergedItems,
    );
    final statusText = res.checkin.isOnTime
        ? 'Tepat Waktu'
        : 'Terlambat ${res.checkin.lateMinutes} menit';
    return (
      success: true,
      message: 'Check-in tercatat ($statusText).',
      record: res.checkin,
      overview: overview,
      checkInLabel: formatCheckInLabel(res.checkin),
    );
  }

  /// Toggles GPS tracking via `:8001/worker/location` after verifying permissions.
  static Future<({WorkerGpsTelemetryState? telemetry, String? errorMessage})>
  toggleRemoteGps({
    required bool targetActive,
    required bool isOtwActive,
    required WorkerLocationSyncHelper locationHelper,
    required WorkerIdentityApiService workerIdentityApi,
    required String sharedWithOrgName,
  }) async {
    if (targetActive) {
      final gps = await locationHelper.ensurePermissionAndCaptureSample(
        isOtwActive: isOtwActive,
      );
      if (gps.sample == null || gps.errorMessage != null) {
        return (
          telemetry: null,
          errorMessage: gps.errorMessage ?? 'Lokasi GPS tidak tersedia.',
        );
      }
      final updated = await workerIdentityApi.updateLocation(
        isTracking: true,
        latitude: gps.sample!.latitude,
        longitude: gps.sample!.longitude,
        accuracyMeters: gps.sample!.accuracyMeters,
        sharedWithOrgName: sharedWithOrgName,
      );
      return (telemetry: updated, errorMessage: null);
    }

    await locationHelper.stopTracking();
    final updated = await workerIdentityApi.updateLocation(
      isTracking: false,
      sharedWithOrgName: sharedWithOrgName,
    );
    return (telemetry: updated, errorMessage: null);
  }

  /// Refreshes a single task detail (falling back to full task list) after a mutation.
  static Future<({ServiceOrderModel? order, List<ServiceOrderModel>? fullList})>
  refreshOrderAfterMutation({
    required OrderJasaApiService orderJasaApi,
    required String assignmentId,
  }) async {
    try {
      final detail = await orderJasaApi.fetchWorkerTaskDetail(assignmentId);
      if (detail.id.isNotEmpty) {
        return (order: detail, fullList: null);
      }
    } catch (_) {
      // Fallback to task list when detail endpoint isn't available or returns sparse payload.
    }
    final list = await orderJasaApi.fetchWorkerTasks();
    return (order: null, fullList: list);
  }

  /// Builds the `:8007/worker/tasks/{id}/diagnosis` payload from form fields.
  static Map<String, dynamic> buildDiagnosisRequestPayload({
    required String findings,
    String rootCause = '',
    List<String> recommendedActions = const <String>[],
    List<String> damagePhotos = const <String>[],
    required List<ServiceOrderWorkItem> workItems,
    List<ServiceOrderSparepartItem> spareparts =
        const <ServiceOrderSparepartItem>[],
    required bool inPersonApproved,
  }) {
    return <String, dynamic>{
      'findings': findings,
      if (rootCause.trim().isNotEmpty) 'root_cause': rootCause.trim(),
      if (recommendedActions.isNotEmpty)
        'recommended_actions': recommendedActions.join('\n'),
      if (damagePhotos.isNotEmpty) 'diagnosis_photos': damagePhotos,
      'work_items': [
        for (final w in workItems)
          <String, dynamic>{
            'id': w.id,
            'title': w.title,
            'description': w.description,
            'unit_price_idr': w.price,
            'qty': w.quantity,
            'estimated_minutes': w.estimatedMinutes,
          },
      ],
      'part_items': [
        for (final p in spareparts)
          <String, dynamic>{
            'id': p.id,
            'part_name': p.name,
            'sku': p.sku,
            'qty': p.quantity,
            'unit_price_idr': p.baseUnitPrice,
            'source': switch (p.source) {
              SparepartSource.customerOwn => 'CUSTOMER_SUPPLIED',
              SparepartSource.merchant05a => 'SERVIO_MERCHANT',
              SparepartSource.provider => 'PROVIDER_SUPPLIED',
            },
            if (p.specification != null && p.specification!.trim().isNotEmpty)
              'specification': p.specification!.trim(),
          },
      ],
      'in_person_approved': inPersonApproved,
    };
  }

  /// Builds the `:8007/worker/tasks/{id}/execution/finish` payload from form fields.
  static Map<String, dynamic> buildExecutionRequestPayload({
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
    return <String, dynamic>{
      'summary': workSummary,
      'execution_notes': workSummary,
      'test_result': testResults,
      if (notes.trim().isNotEmpty) 'notes': notes.trim(),
      if (voltage.trim().isNotEmpty) 'voltage': voltage.trim(),
      if (currentAmpere.trim().isNotEmpty) 'current_ampere': currentAmpere.trim(),
      if (freonPsi.trim().isNotEmpty) 'freon_psi': freonPsi.trim(),
      if (outputTemp.trim().isNotEmpty) 'output_temp': outputTemp.trim(),
      'before_photos': beforePhotos,
      'after_photos': afterPhotos,
      'evidence': [
        for (final b in beforePhotos)
          <String, dynamic>{'evidence_type': 'BEFORE', 'media_reference': b},
        for (final a in afterPhotos)
          <String, dynamic>{'evidence_type': 'AFTER', 'media_reference': a},
      ],
    };
  }

  /// Parses diagnosis payload fields for offline local transition fallback.
  static ({
    String findings,
    String rootCause,
    List<String> recommendedActions,
    List<String> damagePhotoLabels,
    List<ServiceOrderWorkItem> workItems,
    List<ServiceOrderSparepartItem> spareparts,
    bool inPersonApproved,
  })
  parseDiagnosisPayload(Map<String, dynamic> payload) {
    final workItems = <ServiceOrderWorkItem>[];
    final rawWork = payload['work_items'];
    if (rawWork is List) {
      for (var i = 0; i < rawWork.length; i++) {
        final item = rawWork[i];
        if (item is ServiceOrderWorkItem) {
          workItems.add(item);
        } else if (item is Map) {
          workItems.add(
            ServiceOrderWorkItem(
              id: (item['id'] ?? 'wrk-$i').toString(),
              title: (item['title'] ?? item['name'] ?? 'Jasa Servis').toString(),
              description: (item['description'] ?? '').toString(),
              price: _toInt(item['price'] ?? item['unit_price_idr']),
              quantity: _toInt(item['quantity'] ?? item['qty'], 1),
            ),
          );
        }
      }
    }

    final spareparts = <ServiceOrderSparepartItem>[];
    final rawParts = payload['part_items'] ?? payload['spareparts'];
    if (rawParts is List) {
      for (var i = 0; i < rawParts.length; i++) {
        final item = rawParts[i];
        if (item is ServiceOrderSparepartItem) {
          spareparts.add(item);
        } else if (item is Map) {
          final rawSource = (item['source'] ?? '').toString().toUpperCase();
          final source = switch (rawSource) {
            'CUSTOMER_SUPPLIED' || 'CUSTOMER_OWN' => SparepartSource.customerOwn,
            'SERVIO_MERCHANT' || 'MERCHANT' => SparepartSource.merchant05a,
            _ => SparepartSource.provider,
          };
          spareparts.add(
            ServiceOrderSparepartItem(
              id: (item['id'] ?? 'prt-$i').toString(),
              name: (item['part_name'] ?? item['name'] ?? 'Sparepart').toString(),
              sku: (item['sku'] ?? 'SKU-$i').toString(),
              quantity: _toInt(item['qty'] ?? item['quantity'], 1),
              baseUnitPrice: _toInt(item['unit_price_idr'] ?? item['unit_price']),
              source: source,
            ),
          );
        }
      }
    }

    final rawRec = payload['recommended_actions'];
    final recommendedActions = rawRec is String
        ? rawRec
            .split(RegExp(r'[\n,;]+'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : _toStringList(rawRec);
    return (
      findings: (payload['findings_summary'] ?? payload['findings'] ?? '').toString(),
      rootCause: (payload['root_cause'] ?? payload['rootCause'] ?? '').toString(),
      recommendedActions: recommendedActions,
      damagePhotoLabels: _toStringList(
        payload['diagnosis_photos'] ?? payload['damage_photo_labels'],
      ),
      workItems: workItems,
      spareparts: spareparts,
      inPersonApproved: payload['in_person_approved'] == true,
    );
  }

  /// Parses execution finish payload fields for offline local transition fallback.
  static ({
    List<String> beforePhotos,
    List<String> afterPhotos,
    String workSummary,
    String testResults,
    String notes,
    String voltage,
    String currentAmpere,
    String freonPsi,
    String outputTemp,
  })
  parseExecutionPayload(Map<String, dynamic> payload) {
    final before = _toStringList(payload['before_photos']).toList();
    final after = _toStringList(payload['after_photos']).toList();
    final evidences = payload['evidence'] ?? payload['evidences'];
    if (evidences is List) {
      for (final item in evidences) {
        if (item is Map) {
          final type = (item['evidence_type'] ?? item['type'] ?? '')
              .toString()
              .toUpperCase();
          final url = (item['media_reference'] ?? item['url'] ?? '')
              .toString()
              .trim();
          if (url.isEmpty) continue;
          if (type == 'BEFORE' && !before.contains(url)) before.add(url);
          if (type == 'AFTER' && !after.contains(url)) after.add(url);
        }
      }
    }
    return (
      beforePhotos: before,
      afterPhotos: after,
      workSummary:
          (payload['summary'] ??
                  payload['execution_notes'] ??
                  payload['work_summary'] ??
                  'Selesai')
              .toString(),
      testResults:
          (payload['test_result'] ?? payload['test_results'] ?? 'Normal')
              .toString(),
      notes: (payload['notes'] ?? '').toString(),
      voltage: (payload['voltage'] ?? '').toString(),
      currentAmpere: (payload['current_ampere'] ?? '').toString(),
      freonPsi: (payload['freon_psi'] ?? '').toString(),
      outputTemp: (payload['output_temp'] ?? '').toString(),
    );
  }

  /// Builds a local [WorkerFollowUpDraftModel] for offline mode.
  static WorkerFollowUpDraftModel buildOfflineFollowUpDraft(
    ServiceOrderModel current,
    Map<String, dynamic> payload,
  ) {
    return WorkerFollowUpDraftModel(
      originalOrderId: current.id,
      serviceId: current.serviceId,
      serviceTitle: current.serviceTitle,
      providerId: current.providerId,
      providerName: current.providerName,
      complaintSummary: current.issueDetails,
      diagnosisSummary:
          (payload['diagnosis_summary'] ?? current.diagnosis?.findings ?? '')
              .toString(),
      savedAddressLabel: '${current.addressStreet}, ${current.cityLabel}',
      draftId: 'draft-${DateTime.now().millisecondsSinceEpoch}',
      status: 'DRAFT',
      recommendedDate: payload['recommended_date']?.toString(),
      recommendedSlot: payload['recommended_slot']?.toString(),
      notes: payload['notes']?.toString(),
    );
  }

  /// Default legacy SOP checklist items for a job workspace.
  static List<WorkerLegacySopStep> defaultLegacySopSteps({
    required bool completed,
  }) {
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

  static List<String> _toStringList(Object? raw) {
    if (raw is! List) return const <String>[];
    return raw
        .map((e) => e?.toString().trim() ?? '')
        .where((s) => s.isNotEmpty)
        .toList(growable: false);
  }

  static int _toInt(Object? raw, [int fallback = 0]) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
    return fallback;
  }
}

/// Live `:8007` async task & warranty action methods for [WorkerPortalController].
extension WorkerPortalRemoteActions on WorkerPortalController {
  Future<ServiceOrderModel?> respondAssignmentAsync(
    String jobId, {
    required String decision,
    String? reason,
    String? notes,
  }) async {
    final normalized = decision.trim().toUpperCase();
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      return normalized == 'ACCEPT'
          ? acceptAssignment(jobId)
          : rejectAssignment(jobId, reason: reason ?? 'Lainnya');
    }
    return _runOrderMutation(
      jobId,
      fallbackError: 'Gagal merespon penugasan.',
      action: (asgId, _, _) => _orderJasaApi.respondWorkerTask(
        assignmentId: asgId,
        decision: normalized,
        reason: reason,
        notes: notes,
      ),
    );
  }

  Future<ServiceOrderModel?> triggerVisitActionAsync(
    String jobId, {
    required String action,
  }) async {
    final normalized = action.trim().toUpperCase();
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      return switch (normalized) {
        'OTW' => startTrip(jobId),
        'ARRIVED' => arriveAtLocation(jobId),
        'START_DIAGNOSIS' => beginDiagnosis(jobId),
        'START_EXECUTION' => startExecution(jobId),
        _ => null,
      };
    }
    final epoch = _resetEpoch;
    final updated = await _runOrderMutation(
      jobId,
      fallbackError: 'Gagal memperbarui progres kunjungan.',
      action: (asgId, _, isStale) async {
        await _orderJasaApi.advanceWorkerVisit(
          assignmentId: asgId,
          action: normalized,
        );
        if (isStale()) return;
        if (normalized == 'OTW') {
          final telemetry = await _locationHelper.pushCurrentTelemetry(
            activeTaskAssignmentId: asgId,
            sharedWithOrgName:
                providerOrganizationName ?? 'Mitra Penyedia Jasa',
          );
          if (!isStale() && telemetry != null) _gpsTelemetry = telemetry;
        } else if (normalized == 'ARRIVED') {
          await _locationHelper.stopTracking();
        }
      },
    );
    if (_disposed || epoch != _resetEpoch) return null;
    if (normalized == 'OTW' && updated != null) {
      _startPeriodicTrackingFor(updated);
    }
    return updated;
  }

  Future<ServiceOrderModel?> submitDiagnosisAsync(
    String jobId, {
    required Map<String, dynamic> payload,
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      final p = WorkerPortalRemoteSync.parseDiagnosisPayload(payload);
      return submitDiagnosis(
        jobId,
        findings: p.findings,
        rootCause: p.rootCause,
        recommendedActions: p.recommendedActions,
        damagePhotoLabels: p.damagePhotoLabels,
        workItems: p.workItems,
        spareparts: p.spareparts,
        inPersonApproved: p.inPersonApproved,
      );
    }
    return _runOrderMutation(
      jobId,
      fallbackError: 'Gagal mengirim hasil diagnosis.',
      action: (asgId, _, _) => _orderJasaApi.submitWorkerDiagnosis(
        assignmentId: asgId,
        payload: payload,
      ),
    );
  }

  Future<ServiceOrderModel?> recordInPersonConsentAsync(
    String jobId, {
    String decision = 'APPROVED',
    String notes = '',
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      return decision.toUpperCase() == 'APPROVED'
          ? recordInPersonConsent(jobId, notes: notes)
          : findJobById(jobId);
    }
    return _runOrderMutation(
      jobId,
      fallbackError: 'Gagal mencatat persetujuan pelanggan.',
      action: (_, orderId, _) => _orderJasaApi.recordInPersonConsent(
        orderId: orderId,
        decision: decision.trim().toUpperCase(),
      ),
    );
  }

  Future<ServiceOrderModel?> finishExecutionAsync(
    String jobId, {
    required Map<String, dynamic> payload,
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      final p = WorkerPortalRemoteSync.parseExecutionPayload(payload);
      return finishExecution(
        jobId,
        beforePhotos: p.beforePhotos,
        afterPhotos: p.afterPhotos,
        workSummary: p.workSummary,
        testResults: p.testResults,
        notes: p.notes,
        voltage: p.voltage,
        currentAmpere: p.currentAmpere,
        freonPsi: p.freonPsi,
        outputTemp: p.outputTemp,
      );
    }
    return _runOrderMutation(
      jobId,
      fallbackError: 'Gagal menyelesaikan pengerjaan.',
      action: (asgId, _, _) => _orderJasaApi.finishWorkerExecution(
        assignmentId: asgId,
        payload: payload,
      ),
    );
  }

  Future<ServiceOrderModel?> closeVisitAsync(
    String jobId, {
    String reason = '',
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) return closeVisit(jobId);
    return _runOrderMutation(
      jobId,
      fallbackError: 'Gagal menutup kunjungan.',
      action: (asgId, _, isStale) async {
        await _orderJasaApi.closeWorkerVisit(
          assignmentId: asgId,
          reason: reason,
        );
        if (!isStale()) await _locationHelper.stopTracking();
      },
    );
  }

  Future<bool> submitPaymentIssueAsync(
    String jobId, {
    required String issueKind,
    required String description,
    List<String> evidenceRefs = const <String>[],
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      try {
        if (reportPaymentIssue(
              jobId,
              issueKind: issueKind,
              description: description,
            ) !=
            null) {
          return true;
        }
      } on ArgumentError {
        return false;
      }
      return reportGeneralFieldIssue(
        jobId,
        issueKind: issueKind,
        description: description,
      );
    }
    final epoch = _resetEpoch;
    final updated = await _runOrderMutation(
      jobId,
      fallbackError: 'Gagal melaporkan kendala lapangan.',
      action: (asgId, _, _) => _orderJasaApi.raiseWorkerIssue(
        assignmentId: asgId,
        issueKind: issueKind,
        description: description,
        evidenceRefs: evidenceRefs,
      ),
    );
    if (_disposed || epoch != _resetEpoch) return false;
    return updated != null || _actionErrorMessage == null;
  }

  Future<ServiceOrderModel?> submitTripDelayAsync(
    String jobId, {
    required int delayMinutes,
    required String reason,
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      return reportTripDelay(jobId, delayMinutes: delayMinutes, reason: reason);
    }
    return _runSubmitting<ServiceOrderModel?>(
      fallbackError: 'Gagal melaporkan keterlambatan perjalanan.',
      action: (isStale) async {
        final updated = await _orderJasaApi.reportWorkerDelay(
          assignmentId: _resolveAssignmentId(jobId),
          delayMinutes: delayMinutes,
          reason: reason,
        );
        if (isStale()) return null;
        _upsertOrder(updated);
        return updated;
      },
    );
  }

  Future<WorkerFollowUpDraftModel?> proposeFollowUpDraftAsync(
    String jobId, {
    required Map<String, dynamic> payload,
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      final current = findJobById(jobId);
      if (current == null) return null;
      final draft = WorkerPortalRemoteSync.buildOfflineFollowUpDraft(
        current,
        payload,
      );
      _mutateOrder(jobId, (c) => c.copyWith(followUpDraft: draft));
      return draft;
    }
    return _runSubmitting<WorkerFollowUpDraftModel?>(
      fallbackError: 'Gagal mengusulkan jadwal lanjutan.',
      action: (isStale) async {
        final draft = await _orderJasaApi.proposeFollowUpDraft(
          assignmentId: _resolveAssignmentId(jobId),
          payload: payload,
        );
        if (isStale()) return null;
        _mutateOrder(jobId, (c) => c.copyWith(followUpDraft: draft));
        return draft;
      },
    );
  }

  Future<WorkerWarrantyReworkModel?> performWarrantyActionAsync(
    String reworkId, {
    required String action,
    String? completionEvidence,
    String? notes,
  }) async {
    if (!_isRemoteEnabled || _orderJasaApi == null) {
      if (action.trim().toLowerCase() == 'complete') {
        return completeRework(
          reworkId,
          completionPhoto: completionEvidence,
          completionNote: notes ?? 'Perbaikan garansi selesai.',
        );
      }
      return advanceRework(reworkId);
    }
    return _runSubmitting<WorkerWarrantyReworkModel?>(
      fallbackError: 'Gagal memproses tugas garansi.',
      action: (isStale) async {
        final updated = await _orderJasaApi.warrantyAction(
          jobId: reworkId,
          action: action,
          completionEvidence: completionEvidence,
          notes: notes,
        );
        if (isStale()) return null;
        final idx = _reworks.indexWhere((r) => r.id == updated.id);
        if (idx >= 0) {
          _reworks[idx] = updated;
        } else {
          _reworks.insert(0, updated);
        }
        return updated;
      },
    );
  }
}
