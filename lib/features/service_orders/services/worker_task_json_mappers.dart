import '../../worker_portal/models/worker_operational_models.dart';
import '../../worker_portal/models/worker_portal_enums.dart';
import '../../worker_portal/models/worker_portal_models.dart';
import '../models/service_order_enums.dart';
import '../models/service_order_models.dart';
import 'order_jasa_json_mappers.dart';

/// Maps a `:8007` `FollowupOrderDraft` payload into [WorkerFollowUpDraftModel].
WorkerFollowUpDraftModel mapFollowUpDraft(
  Map<String, dynamic> raw, {
  Map<String, dynamic>? orderRaw,
}) {
  final snapshot = asJasaMap(raw['draft_snapshot']);
  final serviceSnap = asJasaMap(orderRaw?['service_snapshot']);
  final addrSnap = asJasaMap(orderRaw?['address_snapshot']);

  final rawParts =
      snapshot['recommended_parts'] ??
      raw['recommended_parts'] ??
      raw['required_spareparts'];
  final parts = <ServiceOrderSparepartItem>[];
  if (rawParts is List) {
    for (var i = 0; i < rawParts.length; i++) {
      final item = rawParts[i];
      if (item is Map) {
        final p = Map<String, dynamic>.from(item);
        parts.add(
          ServiceOrderSparepartItem(
            id: asJasaNonEmptyString(p['id']) ?? 'part-$i',
            name:
                asJasaNonEmptyString(p['name'] ?? p['part_name']) ??
                'Suku Cadang',
            sku: asJasaNonEmptyString(p['sku'] ?? p['part_sku']) ?? 'PART',
            quantity: asJasaInt(p['qty'] ?? p['quantity'], 1),
            baseUnitPrice: asJasaInt(
              p['unit_price'] ?? p['unit_price_idr'] ?? p['price'],
            ),
            source: parseSparepartSource(p['source']?.toString()),
            specification: asJasaNonEmptyString(p['specification']),
            linkedProductId: asJasaNonEmptyString(p['linked_product_id']),
            notes: asJasaNonEmptyString(p['notes']),
          ),
        );
      } else if (item != null && item.toString().trim().isNotEmpty) {
        parts.add(
          ServiceOrderSparepartItem(
            id: 'part-$i',
            name: item.toString().trim(),
            sku: 'PART',
            quantity: 1,
            baseUnitPrice: 0,
            source: SparepartSource.provider,
          ),
        );
      }
    }
  }

  final notes = asJasaNonEmptyString(snapshot['notes'] ?? raw['notes']);

  return WorkerFollowUpDraftModel(
    originalOrderId:
        asJasaNonEmptyString(
          raw['origin_order_id'] ?? raw['original_order_id'] ?? orderRaw?['id'],
        ) ??
        '',
    serviceId:
        asJasaNonEmptyString(
          raw['service_offering_id'] ??
              raw['service_id'] ??
              orderRaw?['service_offering_id'],
        ) ??
        '',
    serviceTitle:
        asJasaNonEmptyString(
          raw['service_title'] ??
              serviceSnap['title'] ??
              orderRaw?['service_title'],
        ) ??
        'Layanan Jasa SERVIO',
    providerId:
        asJasaNonEmptyString(
          raw['provider_org_id'] ?? orderRaw?['provider_org_id'],
        ) ??
        '',
    providerName:
        asJasaNonEmptyString(
          raw['provider_name'] ?? orderRaw?['provider_name'],
        ) ??
        'Mitra Penyedia SERVIO',
    complaintSummary:
        asJasaNonEmptyString(
          raw['complaint_summary'] ?? orderRaw?['complaint_text'],
        ) ??
        notes ??
        '-',
    diagnosisSummary:
        asJasaNonEmptyString(
          snapshot['diagnosis_summary'] ?? raw['diagnosis_summary'],
        ) ??
        notes ??
        '-',
    damagePhotos: asJasaStringList(
      raw['damage_photos'] ?? orderRaw?['customer_media_refs'],
    ),
    requiredSpareparts: List<ServiceOrderSparepartItem>.unmodifiable(parts),
    savedAddressLabel:
        asJasaNonEmptyString(
          raw['saved_address_label'] ??
              addrSnap['street_address'] ??
              addrSnap['address_line'],
        ) ??
        '',
    diagnosisPreviouslyPaid:
        (raw['diagnosis_previously_paid'] as bool?) ?? true,
    draftId: asJasaNonEmptyString(raw['id']),
    status: asJasaNonEmptyString(raw['status']),
    activatedOrderId: asJasaNonEmptyString(raw['activated_order_id']),
    eligibilityReason: asJasaNonEmptyString(raw['eligibility_reason']),
    recommendedDate: asJasaNonEmptyString(
      snapshot['recommended_date'] ?? raw['recommended_date'],
    ),
    recommendedSlot: asJasaNonEmptyString(
      snapshot['recommended_slot'] ?? raw['recommended_slot'],
    ),
    notes: notes,
  );
}

/// Maps a `:8007` `WorkerTaskResource` payload into [ServiceOrderModel].
ServiceOrderModel mapWorkerTask(Map<String, dynamic> taskRaw) {
  final orderMap = asJasaMap(taskRaw['order']);
  final merged = <String, dynamic>{
    if (orderMap.isNotEmpty) ...orderMap else ...taskRaw,
  };

  merged['id'] =
      asJasaNonEmptyString(orderMap['id']) ??
      asJasaNonEmptyString(taskRaw['assignment_id']) ??
      '';
  merged['assignment_id'] = asJasaNonEmptyString(taskRaw['assignment_id']);
  merged['assignment_status'] = asJasaNonEmptyString(taskRaw['status']);
  merged['provider_org_id'] ??= taskRaw['provider_org_id'];
  merged['provider_owner_user_id'] ??= taskRaw['provider_owner_user_id'];
  merged['worker_id'] ??= taskRaw['worker_id'];

  if (taskRaw['schedule'] is Map) {
    merged['schedule'] = taskRaw['schedule'];
  }
  if (taskRaw['visit'] is Map) {
    merged['visit'] = taskRaw['visit'];
  }

  final assignedAt = asJasaDateTime(taskRaw['assigned_at']);
  final responseDueAt = asJasaDateTime(taskRaw['response_due_at']);
  if (assignedAt != null) {
    merged['assigned_at_label'] = formatJasaTimestamp(assignedAt);
  }
  if (responseDueAt != null) {
    merged['response_deadline_label'] = formatJasaTimestamp(responseDueAt);
  }

  final mapped = mapServiceOrder(merged);
  final taskWorkerId = asJasaNonEmptyString(taskRaw['worker_id']);
  if (taskWorkerId != null && mapped.workerId != taskWorkerId) {
    return mapped.copyWith(workerId: taskWorkerId);
  }
  return mapped;
}

int _assignmentPriority(String? rawStatus) {
  switch ((rawStatus ?? '').trim().toUpperCase()) {
    case 'ACCEPTED':
      return 4;
    case 'ASSIGNED':
      return 3;
    case 'REJECTED':
    case 'EXPIRED':
    case 'CANCELLED':
      return 0;
    default:
      return 1;
  }
}

bool _isBetterAttempt(
  Map<String, dynamic> candidate,
  Map<String, dynamic> current,
) {
  final candPrio = _assignmentPriority(candidate['status']?.toString());
  final currPrio = _assignmentPriority(current['status']?.toString());
  if (candPrio != currPrio) {
    return candPrio > currPrio;
  }

  final candAssigned = asJasaDateTime(candidate['assigned_at']);
  final currAssigned = asJasaDateTime(current['assigned_at']);
  if (candAssigned != null && currAssigned != null) {
    final cmp = candAssigned.compareTo(currAssigned);
    if (cmp != 0) return cmp > 0;
  } else if (candAssigned != null) {
    return true;
  }

  return asJasaInt(candidate['attempt_no']) > asJasaInt(current['attempt_no']);
}

/// Deduplicates multiple `WorkerAssignmentAttempt` entries per order and sorts newest first.
List<ServiceOrderModel> deduplicateAndMapWorkerTasks(
  List<Map<String, dynamic>> rawTasks,
) {
  final selectedByOrderId = <String, Map<String, dynamic>>{};

  for (final task in rawTasks) {
    final orderMap = asJasaMap(task['order']);
    final key =
        asJasaNonEmptyString(orderMap['id']) ??
        asJasaNonEmptyString(task['assignment_id']) ??
        '';
    if (key.isEmpty) continue;

    final existing = selectedByOrderId[key];
    if (existing == null || _isBetterAttempt(task, existing)) {
      selectedByOrderId[key] = task;
    }
  }

  final winners = selectedByOrderId.values.toList(growable: false);
  winners.sort((a, b) {
    final aTime = asJasaDateTime(a['assigned_at']);
    final bTime = asJasaDateTime(b['assigned_at']);
    if (aTime != null && bTime != null) {
      return bTime.compareTo(aTime);
    }
    if (bTime != null) return 1;
    if (aTime != null) return -1;
    return 0;
  });

  return winners.map(mapWorkerTask).toList(growable: false);
}

WorkerReworkStatus _parseWarrantyStatus(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'ACCEPTED':
      return WorkerReworkStatus.accepted;
    case 'OTW':
    case 'WORKER_OTW':
    case 'WORKER_ON_THE_WAY':
      return WorkerReworkStatus.otw;
    case 'IN_PROGRESS':
    case 'EXECUTING':
      return WorkerReworkStatus.inProgress;
    case 'COMPLETED':
    case 'DONE':
      return WorkerReworkStatus.done;
    case 'ASSIGNED':
    default:
      return WorkerReworkStatus.assigned;
  }
}

/// Maps a `:8007` `/worker/warranty-jobs` payload into [WorkerWarrantyReworkModel].
WorkerWarrantyReworkModel mapWarrantyRework(Map<String, dynamic> raw) {
  final caseId = asJasaNonEmptyString(raw['case_id']) ?? '';
  final fallbackCaseNum = caseId.isNotEmpty
      ? 'WRK-${caseId.length > 8 ? caseId.substring(0, 8).toUpperCase() : caseId.toUpperCase()}'
      : 'WRK-GARANSI';

  final scheduledRaw = asJasaNonEmptyString(raw['scheduled_date']);
  final scheduledDt = asJasaDateTime(scheduledRaw);
  final nowLocal = DateTime.now().toLocal();
  final isToday =
      scheduledDt != null &&
      scheduledDt.toLocal().year == nowLocal.year &&
      scheduledDt.toLocal().month == nowLocal.month &&
      scheduledDt.toLocal().day == nowLocal.day;

  final slaDt = asJasaDateTime(raw['sla_deadline_at']);
  final createdDt = asJasaDateTime(raw['created_at']);
  final updatedDt = asJasaDateTime(raw['updated_at']);
  final status = _parseWarrantyStatus(raw['status']?.toString());
  final completionEvidence = asJasaNonEmptyString(raw['completion_evidence']);

  return WorkerWarrantyReworkModel(
    id: asJasaNonEmptyString(raw['id']) ?? '',
    caseNumber: asJasaNonEmptyString(raw['case_number']) ?? fallbackCaseNum,
    sourceOrderId: asJasaNonEmptyString(raw['source_order_id']) ?? '',
    orderNumber:
        asJasaNonEmptyString(raw['order_no']) ??
        asJasaNonEmptyString(raw['source_order_id']) ??
        '-',
    serviceTitle:
        asJasaNonEmptyString(raw['service_title']) ??
        'Perbaikan Garansi Layanan',
    customerName:
        asJasaNonEmptyString(raw['customer_name']) ?? 'Pelanggan SERVIO',
    customerPhone: asJasaNonEmptyString(raw['customer_phone']) ?? '-',
    customerId: asJasaNonEmptyString(raw['customer_id']),
    providerName:
        asJasaNonEmptyString(raw['provider_name']) ?? 'Mitra Penyedia SERVIO',
    addressStreet:
        asJasaNonEmptyString(raw['address_street']) ?? 'Alamat Pelanggan',
    cityLabel: asJasaNonEmptyString(raw['city_label']) ?? 'Indonesia',
    scheduleDateLabel: scheduledDt != null
        ? formatJasaDate(scheduledDt)
        : (scheduledRaw ?? 'Menunggu Jadwal'),
    scheduleTimeLabel:
        asJasaNonEmptyString(raw['schedule_time_label']) ?? 'Sesuai Janji',
    isScheduledToday: isToday,
    submittedDateLabel:
        asJasaNonEmptyString(raw['submitted_date_label']) ??
        (createdDt != null ? formatJasaTimestamp(createdDt) : '-'),
    complaintText:
        asJasaNonEmptyString(raw['complaint_text']) ??
        asJasaNonEmptyString(raw['scope_description']) ??
        '-',
    evidencePhotos: asJasaStringList(raw['evidence_photos']),
    providerInstructions:
        asJasaNonEmptyString(raw['provider_instructions']) ??
        asJasaNonEmptyString(raw['notes']) ??
        asJasaNonEmptyString(raw['scope_description']) ??
        'Lakukan pemeriksaan dan perbaikan ulang sesuai klaim garansi.',
    status: status,
    completionPhoto: completionEvidence,
    completionNote: asJasaNonEmptyString(raw['notes']),
    requestedSolution:
        asJasaNonEmptyString(raw['requested_solution']) ?? 'REWORK',
    workerName: asJasaNonEmptyString(raw['worker_name']) ?? 'Ahmad Teknisi',
    slaDeadlineAtLabel: slaDt != null ? formatJasaTimestamp(slaDt) : null,
    updatedAtLabel: updatedDt != null ? formatJasaTimestamp(updatedDt) : null,
  );
}

/// Maps a `:8007` `GET /orders/{id}/tracking` payload into [ServiceOrderTrackingSnapshot].
ServiceOrderTrackingSnapshot mapOrderTrackingSnapshot(
  Map<String, dynamic> raw,
) {
  return ServiceOrderTrackingSnapshot.fromJson(raw);
}
