import '../../account/models/account_feature_models.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'worker_task_json_mappers.dart';

export 'worker_task_json_mappers.dart';

Map<String, dynamic> asJasaMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> asJasaList(dynamic raw) {
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map>()
      .map((item) => Map<String, dynamic>.from(item))
      .toList(growable: false);
}

int asJasaInt(dynamic raw, [int fallback = 0]) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

int? asJasaNullableInt(dynamic raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim());
  return null;
}

double? asJasaDouble(dynamic raw) {
  if (raw == null) return null;
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  if (raw is String) return double.tryParse(raw.trim());
  return null;
}

String? asJasaNonEmptyString(dynamic raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

List<String> asJasaStringList(dynamic raw) {
  if (raw is! List) return const <String>[];
  return raw
      .map((e) => e?.toString().trim() ?? '')
      .where((s) => s.isNotEmpty)
      .toList(growable: false);
}

List<String> _extractSymptoms(dynamic rawSymptoms) {
  if (rawSymptoms is List) {
    return asJasaStringList(rawSymptoms);
  }
  final map = asJasaMap(rawSymptoms);
  if (map.isEmpty) return const <String>[];

  final result = <String>[];
  for (final key in const ['issues', 'items', 'symptoms']) {
    if (map[key] is List) {
      result.addAll(asJasaStringList(map[key]));
    }
  }
  if (result.isNotEmpty) return result;

  for (final entry in map.entries) {
    final k = entry.key.trim();
    if (k == 'brand' || k == 'model') continue;
    final v = entry.value;
    if (v is List) {
      result.addAll(asJasaStringList(v));
    } else if (v == true) {
      result.add(k);
    } else if (v is String && v.trim().isNotEmpty) {
      result.add(v.trim());
    }
  }
  return List<String>.unmodifiable(result);
}

String? _formatIsoDateLocal(DateTime? dt) {
  if (dt == null) return null;
  final local = dt.toLocal();
  final y = local.year.toString().padLeft(4, '0');
  final m = local.month.toString().padLeft(2, '0');
  final d = local.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

DateTime? asJasaDateTime(dynamic raw) {
  if (raw is DateTime) return raw;
  if (raw is String && raw.trim().isNotEmpty) {
    return DateTime.tryParse(raw.trim());
  }
  return null;
}

String formatJasaDate(DateTime? dt) {
  if (dt == null) return '-';
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  return '$d/$m/${local.year}';
}

String formatJasaTime(DateTime? dt) {
  if (dt == null) return '-';
  final local = dt.toLocal();
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$h:$min';
}

String formatJasaTimestamp(DateTime? dt) {
  if (dt == null) return '-';
  return '${formatJasaDate(dt)} ${formatJasaTime(dt)}';
}

ServiceOrderSubStatus parseServiceSubStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'PENDING_DIAGNOSIS_PAYMENT':
    case 'DIAGNOSIS_PAYMENT_PENDING':
    case 'DIAGNOSIS_PENDING':
      return ServiceOrderSubStatus.diagnosisPending;
    case 'EXECUTION_PAYMENT_PENDING':
    case 'EXECUTION_PENDING':
      return ServiceOrderSubStatus.executionPending;
    case 'PAYMENT_OVERDUE':
      return ServiceOrderSubStatus.paymentOverdue;
    case 'PAID_WAITING_DISPATCH':
    case 'UNASSIGNED':
      return ServiceOrderSubStatus.unassigned;
    case 'ASSIGNED_WAITING_WORKER':
    case 'ASSIGNED_PENDING':
    case 'WORKER_ASSIGNED':
      return ServiceOrderSubStatus.assignedPending;
    case 'WORKER_ACCEPTED':
      return ServiceOrderSubStatus.workerAccepted;
    case 'RESCHEDULE_PROPOSED':
      return ServiceOrderSubStatus.rescheduleProposed;
    case 'WORKER_ON_THE_WAY':
    case 'WORKER_OTW':
      return ServiceOrderSubStatus.workerOtw;
    case 'WORKER_ARRIVED':
      return ServiceOrderSubStatus.workerArrived;
    case 'DIAGNOSIS_IN_PROGRESS':
    case 'DIAGNOSING':
      return ServiceOrderSubStatus.diagnosing;
    case 'DIAGNOSIS_SUBMITTED':
    case 'WAITING_CUSTOMER_CONSENT':
      return ServiceOrderSubStatus.waitingCustomerConsent;
    case 'IN_PERSON_CONSENT_RECORDED':
      return ServiceOrderSubStatus.inPersonConsentRecorded;
    case 'PRICE_APPROVED':
    case 'CONSENT_APPROVED':
    case 'DIAGNOSIS_APPROVED':
      return ServiceOrderSubStatus.priceApproved;
    case 'EXECUTION_IN_PROGRESS':
    case 'EXECUTING':
      return ServiceOrderSubStatus.executing;
    case 'WORKER_FINISHED':
    case 'WORK_FINISHED':
      return ServiceOrderSubStatus.workFinished;
    case 'WAITING_WORKER_CLOSE_VISIT':
      return ServiceOrderSubStatus.waitingWorkerCloseVisit;
    case 'VISIT_CLOSED':
      return ServiceOrderSubStatus.visitClosed;
    case 'EXECUTION_PAID':
    case 'AWAITING_CUSTOMER_CONFIRMATION':
      return ServiceOrderSubStatus.awaitingCustomerConfirmation;
    case 'AUTO_COMPLETED_72H':
      return ServiceOrderSubStatus.autoCompleted72h;
    case 'COMPLETED':
    case 'COMPLETED_NORMAL':
      return ServiceOrderSubStatus.completedNormal;
    case 'CANCELLED_DIAGNOSIS_UNPAID':
      return ServiceOrderSubStatus.cancelledDiagnosisUnpaid;
    case 'CANCELLED_PRICE_REJECTED':
      return ServiceOrderSubStatus.cancelledPriceRejected;
    case 'CANCELLED_SPAREPART_UNAVAILABLE':
      return ServiceOrderSubStatus.cancelledSparepartUnavailable;
    case 'CANCELLED_REMOTE_TIMEOUT':
      return ServiceOrderSubStatus.cancelledRemoteTimeout;
    case 'CANCELLED_OPERATIONAL_FAILURE':
      return ServiceOrderSubStatus.cancelledOperationalFailure;
    case 'CANCELLED_PROVIDER_REJECTED':
      return ServiceOrderSubStatus.cancelledProviderRejected;
    case 'CANCELLED':
    case 'CANCELLED_BEFORE_OTW':
      return ServiceOrderSubStatus.cancelledBeforeOtw;
    default:
      return ServiceOrderSubStatus.unassigned;
  }
}

ServiceOrderMainStatus resolveMainStatus(
  ServiceOrderSubStatus sub,
  String? rawStatus,
) {
  final upper = (rawStatus ?? '').trim().toUpperCase();
  if (upper.startsWith('CANCELLED')) return ServiceOrderMainStatus.cancelled;
  if (upper.startsWith('COMPLETED') || upper == 'AUTO_COMPLETED_72H') {
    return ServiceOrderMainStatus.completed;
  }
  switch (sub) {
    case ServiceOrderSubStatus.diagnosisPending:
    case ServiceOrderSubStatus.executionPending:
    case ServiceOrderSubStatus.paymentOverdue:
      return ServiceOrderMainStatus.pendingPayment;
    case ServiceOrderSubStatus.unassigned:
    case ServiceOrderSubStatus.assignedPending:
    case ServiceOrderSubStatus.workerAccepted:
    case ServiceOrderSubStatus.rescheduleProposed:
      return ServiceOrderMainStatus.scheduled;
    case ServiceOrderSubStatus.completedNormal:
    case ServiceOrderSubStatus.autoCompleted72h:
      return ServiceOrderMainStatus.completed;
    case ServiceOrderSubStatus.cancelledBeforeOtw:
    case ServiceOrderSubStatus.cancelledDiagnosisUnpaid:
    case ServiceOrderSubStatus.cancelledPriceRejected:
    case ServiceOrderSubStatus.cancelledSparepartUnavailable:
    case ServiceOrderSubStatus.cancelledRemoteTimeout:
    case ServiceOrderSubStatus.cancelledOperationalFailure:
    case ServiceOrderSubStatus.cancelledProviderRejected:
      return ServiceOrderMainStatus.cancelled;
    default:
      return ServiceOrderMainStatus.inProgress;
  }
}

TrackingStatus resolveTrackingStatus(String? rawStatus, String? rawTracking) {
  switch ((rawTracking ?? '').trim().toUpperCase()) {
    case 'DEPARTED':
      return TrackingStatus.departed;
    case 'NEARBY':
      return TrackingStatus.nearby;
    case 'ARRIVED':
      return TrackingStatus.arrived;
    case 'INACTIVE':
      return TrackingStatus.inactive;
  }
  switch ((rawStatus ?? '').trim().toUpperCase()) {
    case 'WORKER_ON_THE_WAY':
    case 'WORKER_OTW':
      return TrackingStatus.departed;
    case 'WORKER_ARRIVED':
    case 'DIAGNOSIS_IN_PROGRESS':
    case 'DIAGNOSING':
    case 'EXECUTION_IN_PROGRESS':
    case 'EXECUTING':
      return TrackingStatus.arrived;
    default:
      return TrackingStatus.inactive;
  }
}

SparepartSource parseSparepartSource(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'SERVIO_MERCHANT':
    case 'MERCHANT_05A':
      return SparepartSource.merchant05a;
    case 'CUSTOMER_SUPPLIED':
    case 'CUSTOMER':
    case 'CUSTOMER_OWN':
      return SparepartSource.customerOwn;
    case 'PROVIDER_SUPPLIED':
    case 'PROVIDER':
    default:
      return SparepartSource.provider;
  }
}

ServicePaymentMethod? parseServicePaymentMethod(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'QRIS':
      return ServicePaymentMethod.qris;
    case 'BCA_VA':
    case 'VA_BCA':
      return ServicePaymentMethod.bcaVa;
    case 'MANDIRI_VA':
    case 'VA_MANDIRI':
      return ServicePaymentMethod.mandiriVa;
    case 'BRI_VA':
    case 'VA_BRI':
      return ServicePaymentMethod.briVa;
    case 'BNI_VA':
    case 'VA_BNI':
      return ServicePaymentMethod.bniVa;
    case 'GOPAY':
      return ServicePaymentMethod.gopay;
    default:
      return null;
  }
}

ServiceOrderDiagnosis? mapDiagnosis(dynamic rawDiag, {String? workerName}) {
  final diag = asJasaMap(rawDiag);
  if (diag.isEmpty) return null;

  final workItems = asJasaList(diag['work_items']).map((w) {
    return ServiceOrderWorkItem(
      id: (w['id'] ?? '').toString(),
      title: (w['title'] ?? w['work_title'] ?? 'Pekerjaan Jasa').toString(),
      description: (w['description'] ?? '').toString(),
      price: asJasaInt(w['unit_price'] ?? w['unit_price_idr'] ?? w['price']),
      estimatedMinutes: asJasaInt(w['estimated_minutes'], 30),
      quantity: asJasaInt(w['qty'] ?? w['quantity'], 1),
    );
  }).toList(growable: false);

  final spareparts = asJasaList(diag['spareparts'] ?? diag['part_items']).map((p) {
    return ServiceOrderSparepartItem(
      id: (p['id'] ?? '').toString(),
      name: (p['name'] ?? p['part_name'] ?? 'Suku Cadang').toString(),
      sku: (p['sku'] ?? p['part_sku'] ?? 'PART').toString(),
      quantity: asJasaInt(p['qty'] ?? p['quantity'], 1),
      baseUnitPrice: asJasaInt(p['unit_price'] ?? p['unit_price_idr'] ?? p['price']),
      source: parseSparepartSource(p['source']?.toString()),
      specification: p['specification']?.toString(),
      linkedProductId: p['linked_product_id']?.toString(),
      notes: p['notes']?.toString(),
    );
  }).toList(growable: false);

  final recRaw = diag['recommended_actions'];
  final List<String> recommendations;
  if (recRaw is List) {
    recommendations = recRaw.map((e) => e.toString()).toList(growable: false);
  } else if (diag['recommended_action'] != null &&
      diag['recommended_action'].toString().trim().isNotEmpty) {
    recommendations = <String>[diag['recommended_action'].toString().trim()];
  } else {
    recommendations = const <String>[];
  }

  return ServiceOrderDiagnosis(
    version: asJasaInt(diag['version_no'] ?? diag['version'], 1),
    findings: (diag['findings_summary'] ?? diag['findings'] ?? '-').toString(),
    rootCause: (diag['root_cause'] ?? '-').toString(),
    recommendedActions: recommendations,
    damagePhotoLabels: (diag['diagnosis_photos'] is List &&
            (diag['diagnosis_photos'] as List).isNotEmpty)
        ? (diag['diagnosis_photos'] as List)
            .map((e) => e.toString())
            .toList(growable: false)
        : (diag['damage_photo_labels'] is List)
        ? (diag['damage_photo_labels'] as List)
            .map((e) => e.toString())
            .toList(growable: false)
        : const <String>[],
    workItems: workItems,
    spareparts: spareparts,
    workerName: workerName,
    rejectReason: diag['reject_reason']?.toString(),
  );
}

ServiceOrderProof? mapExecutionProof(
  dynamic rawExec, {
  String? orderStatus,
}) {
  final exec = asJasaMap(rawExec);
  if (exec.isEmpty) return null;
  final statusRaw =
      (exec['proof_review_status'] ?? exec['status'] ?? 'PENDING_REVIEW')
          .toString()
          .toUpperCase();
  final orderUpper = (orderStatus ?? '').trim().toUpperCase();
  final ProofReviewStatus proofStatus;
  if (statusRaw == 'VERIFIED' ||
      statusRaw == 'APPROVED' ||
      orderUpper == 'COMPLETED' ||
      orderUpper == 'COMPLETED_NORMAL' ||
      orderUpper == 'AUTO_COMPLETED_72H') {
    proofStatus = ProofReviewStatus.verified;
  } else if (statusRaw == 'REVISION_REQUESTED' || statusRaw == 'REJECTED') {
    proofStatus = ProofReviewStatus.revisionRequested;
  } else {
    proofStatus = ProofReviewStatus.pendingReview;
  }

  final rawTested = asJasaList(exec['tested_parameters']);
  final tested = rawTested.map((t) {
    return ProofTestedParameter(
      parameter: (t['parameter'] ?? t['label'] ?? 'Uji Fungsi').toString(),
      value: (t['actual_value'] ?? t['value'] ?? t['actual'] ?? 'Normal')
          .toString(),
      standard:
          (t['expected_value'] ?? t['standard'] ?? t['expected'] ?? 'Normal')
              .toString(),
      passed: (t['passed'] as bool?) ?? (t['is_pass'] as bool?) ?? true,
    );
  }).toList();

  final beforeLabels = <String>[
    if (exec['before_labels'] is List)
      ...(exec['before_labels'] as List).map((e) => e.toString()),
  ];
  final afterLabels = <String>[
    if (exec['after_labels'] is List)
      ...(exec['after_labels'] as List).map((e) => e.toString()),
  ];

  for (final ev in asJasaList(exec['evidences'])) {
    final evType = (ev['type'] ?? ev['evidence_type'] ?? '')
        .toString()
        .trim()
        .toUpperCase();
    final ref = (ev['url'] ?? ev['media_reference'] ?? '').toString().trim();
    if (ref.isEmpty) continue;
    if (evType == 'BEFORE') {
      beforeLabels.add(ref);
    } else if (evType == 'AFTER' || evType == 'OTHER') {
      afterLabels.add(ref);
    } else if (evType == 'TEST') {
      tested.add(
        ProofTestedParameter(
          parameter: 'Dokumentasi Uji',
          value: ref,
          standard: 'Terlampir',
          passed: true,
        ),
      );
    }
  }

  final testResult = exec['test_result']?.toString().trim() ?? '';
  if (tested.isEmpty && testResult.isNotEmpty) {
    tested.add(
      ProofTestedParameter(
        parameter: 'Hasil Pengujian Unit',
        value: testResult,
        standard: 'Berfungsi Normal',
        passed: true,
      ),
    );
  }

  final summaryText =
      (exec['summary'] ?? exec['execution_notes'] ?? exec['completion_notes'] ?? '')
          .toString()
          .trim();

  return ServiceOrderProof(
    summary: summaryText.isNotEmpty ? summaryText : 'Pekerjaan selesai',
    testedParameters: List<ProofTestedParameter>.unmodifiable(tested),
    beforeLabels: List<String>.unmodifiable(beforeLabels),
    afterLabels: List<String>.unmodifiable(afterLabels),
    sopChecked: (exec['sop_checked'] is List)
        ? (exec['sop_checked'] as List).map((e) => e.toString()).toList(growable: false)
        : const <String>[],
    status: proofStatus,
    revisionNotes: exec['revision_notes']?.toString(),
    customerSignedName: exec['customer_signed_name']?.toString(),
  );
}

ServiceOrderTimelineEvent mapTimelineEvent(Map<String, dynamic> raw, int index) {
  final occurredAt = asJasaDateTime(raw['occurred_at'] ?? raw['created_at']);
  final toStatusRaw = raw['to_status']?.toString();
  final sub = toStatusRaw != null && toStatusRaw.isNotEmpty
      ? parseServiceSubStatus(toStatusRaw)
      : null;
  final eventType = (raw['event_type'] ?? toStatusRaw ?? 'PEMBARUAN').toString();
  final metadata = asJasaMap(raw['metadata']);
  final explicitTitle = asJasaNonEmptyString(raw['title']);
  final explicitDescription =
      asJasaNonEmptyString(raw['description']) ??
      asJasaNonEmptyString(raw['notes']);

  var title = explicitTitle ?? sub?.labelId ?? eventType;
  var description = explicitDescription ?? eventType;

  if (eventType == 'VISIT_DELAYED') {
    title = explicitTitle ?? 'Keterlambatan Kunjungan';
    if (explicitDescription == null) {
      final delayMinutes = asJasaNullableInt(metadata['delay_minutes']);
      final reason = asJasaNonEmptyString(metadata['reason']);
      if (delayMinutes != null && reason != null) {
        description =
            'Teknisi menginformasikan keterlambatan $delayMinutes menit: $reason';
      } else if (delayMinutes != null) {
        description =
            'Teknisi menginformasikan keterlambatan $delayMinutes menit';
      } else if (reason != null) {
        description = 'Teknisi menginformasikan keterlambatan: $reason';
      } else {
        description = 'Teknisi menginformasikan keterlambatan kunjungan';
      }
    }
  }

  return ServiceOrderTimelineEvent(
    id: (raw['id'] ?? raw['sequence_no'] ?? 'tl-$index').toString(),
    title: title,
    description: description,
    timestampLabel: (raw['timestamp_label']?.toString().isNotEmpty == true)
        ? raw['timestamp_label'].toString()
        : formatJasaTimestamp(occurredAt),
    actor: (raw['actor_role'] ?? raw['actor'] ?? 'Sistem').toString(),
    subStatus: sub,
    isCompleted: (raw['is_completed'] as bool?) ?? true,
  );
}

ServiceOrderModel mapServiceOrder(Map<String, dynamic> raw) {
  final serviceSnap = asJasaMap(raw['service_snapshot']);
  final recipientSnap = asJasaMap(raw['recipient_snapshot']);
  final addrSnap = asJasaMap(raw['address_snapshot']);
  final workerMap = asJasaMap(raw['assigned_worker']);
  final workerMembership = asJasaMap(workerMap['membership_snapshot']);
  final symptomsRaw = raw['symptoms'] ?? raw['symptoms_json'];
  final symptomsMap = asJasaMap(symptomsRaw);
  final scheduleMap = asJasaMap(raw['schedule']);
  final visitMap = asJasaMap(raw['visit']);
  final obligations = asJasaList(raw['payment_obligations']);

  final subStatus = parseServiceSubStatus(raw['status']?.toString());
  final mainStatus = resolveMainStatus(subStatus, raw['status']?.toString());
  final workerId = asJasaNonEmptyString(
    workerMap['worker_id'] ??
        workerMap['user_id'] ??
        workerMap['id'] ??
        raw['worker_id'],
  );
  final workerName = asJasaNonEmptyString(
    workerMembership['name'] ?? workerMap['name'] ?? raw['worker_name'],
  );

  final scheduledStart = asJasaDateTime(
    scheduleMap['start_at'] ?? raw['scheduled_start_at'],
  );
  final scheduleIsoDate =
      _formatIsoDateLocal(scheduledStart) ??
      asJasaNonEmptyString(raw['schedule_iso_date']);

  bool isObligationPaid(Map<String, dynamic> o) {
    final s = (o['state'] ?? o['status'] ?? '').toString().trim().toUpperCase();
    return s == 'PAID' || s == 'NOT_REQUIRED';
  }

  final surveyPaid = obligations.any(
        (o) {
          final p = o['purpose']?.toString().trim().toUpperCase() ?? '';
          return (p == 'DIAGNOSIS' || p == 'DIAGNOSIS_FEE') &&
              isObligationPaid(o);
        },
      ) ||
      (subStatus != ServiceOrderSubStatus.diagnosisPending &&
          subStatus != ServiceOrderSubStatus.paymentOverdue);
  final execPaid = obligations.any(
    (o) {
      final p = o['purpose']?.toString().trim().toUpperCase() ?? '';
      return (p == 'SERVICE_EXECUTION' || p == 'EXECUTION_FEE') &&
          isObligationPaid(o);
    },
  );

  String? activeMethod;
  DateTime? activePaymentDeadline;
  for (final o in obligations) {
    final directMethod = o['payment_method']?.toString();
    if (directMethod != null && directMethod.isNotEmpty) {
      activeMethod = directMethod;
    }
    final attempts = asJasaList(o['attempts']);
    for (final a in attempts) {
      if (a['is_current'] == true || activeMethod == null) {
        final am = (a['method'] ?? a['payment_method'])?.toString();
        if (am != null && am.isNotEmpty) activeMethod = am;
        final exp = asJasaDateTime(a['expires_at']);
        if (exp != null && !isObligationPaid(o)) activePaymentDeadline = exp;
      }
    }
    activePaymentDeadline ??=
        !isObligationPaid(o) ? asJasaDateTime(o['payment_due_at']) : null;
  }

  final timelineRaw = asJasaList(raw['timeline']);
  final timeline = <ServiceOrderTimelineEvent>[];
  for (var i = 0; i < timelineRaw.length; i++) {
    timeline.add(mapTimelineEvent(timelineRaw[i], i));
  }

  final delayedAtDt = asJasaDateTime(visitMap['delayed_at']);
  final followUpRaw = raw['follow_up_draft'];

  return ServiceOrderModel(
    id: (raw['id'] ?? '').toString(),
    orderNumber: (raw['order_no'] ?? raw['order_number'] ?? raw['id'] ?? '').toString(),
    mainStatus: mainStatus,
    subStatus: subStatus,
    serviceId: (raw['service_offering_id'] ?? raw['service_id'] ?? '').toString(),
    serviceTitle:
        (serviceSnap['title'] ?? raw['service_title'] ?? 'Layanan Jasa SERVIO')
            .toString(),
    providerId: (raw['provider_org_id'] ?? raw['provider_id'] ?? '').toString(),
    providerName: (raw['provider_name'] ?? 'Mitra Penyedia SERVIO').toString(),
    customerId: asJasaNonEmptyString(raw['customer_id']),
    providerOwnerUserId: asJasaNonEmptyString(raw['provider_owner_user_id']),
    assignmentId: asJasaNonEmptyString(raw['assignment_id']),
    workerId: workerId,
    workerName: workerName,
    workerPhone: asJasaNonEmptyString(workerMap['phone'] ?? workerMembership['phone']),
    brand: (symptomsMap['brand'] ?? raw['brand'] ?? 'Unit Pelanggan').toString(),
    issueDetails: (raw['complaint_text'] ?? raw['issue_details'] ?? '-').toString(),
    attachmentNames: asJasaStringList(raw['customer_media_refs']),
    symptoms: _extractSymptoms(symptomsRaw),
    addressStreet:
        (addrSnap['street_address'] ??
                addrSnap['address_line'] ??
                raw['address_street'] ??
                'Alamat Layanan')
            .toString(),
    addressNotes: (addrSnap['notes'] ?? '').toString(),
    cityCode: (addrSnap['city_code'] ?? '').toString(),
    cityLabel: (addrSnap['city'] ?? addrSnap['city_name'] ?? 'Indonesia').toString(),
    destinationLat: asJasaDouble(addrSnap['latitude'] ?? addrSnap['lat']),
    destinationLng: asJasaDouble(addrSnap['longitude'] ?? addrSnap['lng']),
    scheduleMode: (raw['schedule_mode'] ?? 'SLOT').toString(),
    scheduledDateLabel: (raw['scheduled_date_label']?.toString().isNotEmpty == true)
        ? raw['scheduled_date_label'].toString()
        : formatJasaDate(scheduledStart),
    scheduledTimeLabel: (raw['scheduled_time_label']?.toString().isNotEmpty == true)
        ? raw['scheduled_time_label'].toString()
        : formatJasaTime(scheduledStart),
    scheduleIsoDate: scheduleIsoDate,
    surveyFee: asJasaInt(raw['diagnosis_fee_idr'] ?? raw['survey_fee']),
    platformFee: asJasaInt(raw['platform_fee_idr']),
    feeWorker: asJasaNullableInt(raw['fee_worker_idr'] ?? raw['worker_fee_idr']),
    paymentMethod: parseServicePaymentMethod(activeMethod),
    isSurveyPaid: surveyPaid,
    isExecutionPaid: execPaid,
    paymentDeadline: activePaymentDeadline,
    trackingActive: subStatus == ServiceOrderSubStatus.workerOtw ||
        subStatus == ServiceOrderSubStatus.workerArrived,
    trackingStatus: resolveTrackingStatus(
      raw['status']?.toString(),
      raw['tracking_status']?.toString(),
    ),
    trackingLat: asJasaDouble(visitMap['last_worker_lat']) ?? 0.0,
    trackingLng: asJasaDouble(visitMap['last_worker_lng']) ?? 0.0,
    trackingEtaMinutes: asJasaInt(visitMap['eta_minutes']),
    trackingDistanceKm: asJasaDouble(visitMap['distance_km']) ?? 0.0,
    delayMinutes: asJasaNullableInt(visitMap['delay_minutes']),
    delayReason: asJasaNonEmptyString(visitMap['delay_reason']),
    delayedAtLabel: delayedAtDt != null ? formatJasaTimestamp(delayedAtDt) : null,
    diagnosis: mapDiagnosis(raw['diagnosis'] ?? raw['latest_diagnosis'], workerName: workerName),
    proof: mapExecutionProof(
      raw['execution'],
      orderStatus: raw['status']?.toString(),
    ),
    timeline: timeline,
    customerName: asJasaNonEmptyString(
      recipientSnap['name'] ??
          recipientSnap['recipient_name'] ??
          raw['customer_name'],
    ),
    customerPhone: asJasaNonEmptyString(
      recipientSnap['phone'] ??
          recipientSnap['recipient_phone'] ??
          raw['customer_phone'],
    ),
    categoryName: asJasaNonEmptyString(serviceSnap['category_name']),
    subcategoryName: asJasaNonEmptyString(
      serviceSnap['subcategory_name'] ?? serviceSnap['subcategory'],
    ),
    serviceMode: asJasaNonEmptyString(serviceSnap['mode'] ?? raw['service_mode']),
    assignedAtLabel: asJasaNonEmptyString(raw['assigned_at_label']),
    responseDeadlineLabel: asJasaNonEmptyString(raw['response_deadline_label']),
    assignmentStatus: asJasaNonEmptyString(raw['assignment_status']),
    followUpDraft: followUpRaw is Map
        ? mapFollowUpDraft(asJasaMap(followUpRaw), orderRaw: raw)
        : null,
    cancelReason: (raw['cancel_reason'] ?? raw['cancel_reason_code'])?.toString(),
  );
}

ServiceLogbookEntry mapLogbookEntry(Map<String, dynamic> raw) {
  final partsRaw = raw['parts_replaced'];
  final parts = partsRaw is List
      ? partsRaw.map((e) => e.toString()).toList(growable: false)
      : const <String>[];
  final orderId = (raw['order_id'] ?? raw['id'] ?? '').toString();
  final serviceId =
      (raw['linked_service_id'] ?? raw['service_offering_id'] ?? '').toString();

  return ServiceLogbookEntry(
    id: (raw['id'] ?? 'log-$orderId').toString(),
    orderId: orderId,
    dateLabel: (raw['completed_date_label'] ?? raw['date_label'] ?? '-').toString(),
    title: (raw['service_title'] ?? raw['title'] ?? 'Layanan Jasa SERVIO').toString(),
    assetName: (raw['asset_name'] ?? 'Unit Pelanggan').toString(),
    providerId: (raw['provider_org_id'] ?? raw['provider_id'] ?? '').toString(),
    providerName: (raw['provider_name'] ?? 'Mitra SERVIO').toString(),
    technicianName: (raw['technician_name'] ?? 'Teknisi SERVIO').toString(),
    linkedServiceId: serviceId,
    costIdr: asJasaInt(raw['total_cost_idr'] ?? raw['cost_idr']),
    partsReplaced: parts,
    technicianNotes: (raw['technician_notes'] ?? '').toString(),
    rebookOrderId: orderId,
  );
}
