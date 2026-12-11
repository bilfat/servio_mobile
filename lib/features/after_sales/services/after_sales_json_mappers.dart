import '../models/after_sales_models.dart';

Map<String, dynamic> asAsMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  return const <String, dynamic>{};
}

List<Map<String, dynamic>> asAsList(dynamic raw) {
  if (raw is! List) return const <Map<String, dynamic>>[];
  return raw
      .whereType<Map>()
      .map((e) => Map<String, dynamic>.from(e))
      .toList(growable: false);
}

int asAsInt(dynamic raw, [int fallback = 0]) {
  if (raw is int) return raw;
  if (raw is num) return raw.round();
  if (raw is String) return int.tryParse(raw.trim()) ?? fallback;
  return fallback;
}

List<String> asAsStringList(dynamic raw) {
  if (raw is! List) return const <String>[];
  return raw.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList(growable: false);
}

String formatAsTimestamp(dynamic rawIso) {
  final str = rawIso?.toString().trim() ?? '';
  if (str.isEmpty) return '-';
  final dt = DateTime.tryParse(str);
  if (dt == null) return str;
  final local = dt.toLocal();
  final d = local.day.toString().padLeft(2, '0');
  final m = local.month.toString().padLeft(2, '0');
  final h = local.hour.toString().padLeft(2, '0');
  final min = local.minute.toString().padLeft(2, '0');
  return '$d/$m/${local.year} $h:$min';
}

AfterSalesCategory parseAsCategory(String? rawKind, {String? caseType}) {
  final kind = (rawKind ?? '').trim().toUpperCase();
  final type = (caseType ?? '').trim().toUpperCase();
  if (kind == 'SERVICE' || type == 'SERVICE_WARRANTY') {
    return AfterSalesCategory.service;
  }
  return AfterSalesCategory.product;
}

ClaimSolutionType parseSolutionType(String? raw) {
  switch ((raw ?? '').trim().toUpperCase()) {
    case 'REWORK':
      return ClaimSolutionType.rework;
    case 'REFUND':
      return ClaimSolutionType.refund;
    case 'REPLACEMENT':
    default:
      return ClaimSolutionType.replacement;
  }
}

AfterSalesMainStatus parseAsMainStatus(String? mainStatus, String? substate) {
  final sub = (substate ?? '').trim().toUpperCase();
  switch ((mainStatus ?? '').trim().toUpperCase()) {
    case 'SUBMITTED':
      return AfterSalesMainStatus.submitted;
    case 'UNDER_REVIEW':
      return AfterSalesMainStatus.underReview;
    case 'ACTION_REQUIRED':
      if (sub == 'AWAITING_CUSTOMER_INFO') {
        return AfterSalesMainStatus.awaitingCustomerInfo;
      }
      if (sub == 'AWAITING_RETURN_SHIPMENT' || sub == 'AWAITING_RETURN') {
        return AfterSalesMainStatus.awaitingReturn;
      }
      return AfterSalesMainStatus.awaitingCustomerConsent;
    case 'IN_RESOLUTION':
      return AfterSalesMainStatus.inResolution;
    case 'COMPLETED':
      return AfterSalesMainStatus.completed;
    case 'REJECTED':
      return AfterSalesMainStatus.rejected;
    case 'CANCELLED':
      return AfterSalesMainStatus.cancelled;
    default:
      return AfterSalesMainStatus.submitted;
  }
}

ReturnShipmentStatus parseReturnShipmentStatus(String? rawMain, Map<String, dynamic> rawCase) {
  final inspection = asAsMap(rawCase['return_inspection']);
  final receipt = asAsMap(rawCase['return_receipt']);
  final shipment = asAsMap(rawCase['return_shipment']);
  final status = (rawMain ?? '').trim().toUpperCase();
  if (status == 'COMPLETED') return ReturnShipmentStatus.resolved;
  if (status == 'REJECTED') return ReturnShipmentStatus.rejected;
  if (inspection.isNotEmpty) return ReturnShipmentStatus.inspection;
  if (receipt.isNotEmpty) return ReturnShipmentStatus.itemReceived;
  if (shipment.isNotEmpty) return ReturnShipmentStatus.returnShipped;
  if (status == 'ACTION_REQUIRED') return ReturnShipmentStatus.waitingReturn;
  if (status == 'IN_RESOLUTION') return ReturnShipmentStatus.approved;
  return ReturnShipmentStatus.requested;
}

WarrantyCardModel mapWarrantyEntitlement(Map<String, dynamic> raw) {
  final category = parseAsCategory(raw['source_kind']?.toString());
  final remainingDays = asAsInt(raw['remaining_days']);
  final expiresAt = raw['expires_at']?.toString();
  final statusUpper = (raw['status'] ?? 'ACTIVE').toString().toUpperCase();
  final hasClaimHistory =
      (raw['has_active_case'] as bool?) ??
      (asAsInt(raw['claimed_quantity']) > 0);
  final isActive =
      (raw['is_active'] as bool?) ??
      (statusUpper == 'ACTIVE' && remainingDays >= 0);

  final durationDays = asAsInt(raw['snapshot_duration_days'], 30);
  final validLabel = expiresAt != null && expiresAt.isNotEmpty
      ? 'Berlaku s/d ${formatAsTimestamp(expiresAt)} ($remainingDays hr)'
      : 'Berlaku $durationDays Hari Kalender';

  return WarrantyCardModel(
    id: (raw['id'] ?? '').toString(),
    orderId: (raw['order_id'] ?? '').toString(),
    orderNumber: (raw['order_number'] ?? raw['order_id'] ?? '-').toString(),
    title: (raw['item_title'] ?? raw['snapshot_name'] ?? 'Garansi SERVIO').toString(),
    partnerId: (raw['owner_org_id'] ?? '').toString(),
    partnerName: (raw['organization_name'] ?? raw['owner_org_id'] ?? 'Mitra SERVIO').toString(),
    category: category,
    validUntilLabel: validLabel,
    remainingDays: remainingDays,
    quantity: asAsInt(raw['quantity'], 1),
    termsSummary: (raw['snapshot_name'] ?? 'Perlindungan Garansi Resmi SERVIO').toString(),
    isActive: isActive,
    hasClaimHistory: hasClaimHistory,
    orderedAtLabel: formatAsTimestamp(raw['ordered_at']),
    completedAtLabel: formatAsTimestamp(raw['source_completed_at']),
    coverageItems: asAsStringList(raw['snapshot_coverage']),
    exclusionItems: asAsStringList(raw['snapshot_exclusion']),
    itemImageLabel: raw['item_image_url']?.toString(),
  );
}

WarrantyClaimCaseModel mapAfterSalesCase(Map<String, dynamic> raw) {
  final items = asAsList(raw['items']);
  final firstItem = items.isNotEmpty ? items.first : const <String, dynamic>{};
  final catalogSnap = asAsMap(firstItem['catalog_snapshot']);
  final latestProp = asAsMap(raw['latest_proposal']);
  final proposals = asAsList(raw['proposals']);
  final propMap = latestProp.isNotEmpty
      ? latestProp
      : (proposals.isNotEmpty ? proposals.first : const <String, dynamic>{});
  final returnShip = asAsMap(raw['return_shipment']);
  final returnInstr = asAsMap(raw['return_instruction']);
  final resolution = asAsMap(raw['resolution']);
  final shippingExp = asAsMap(raw['shipping_expenses']);
  final warrantyJobMap = asAsMap(raw['warranty_job']);
  final externalRefs = asAsList(raw['external_refs']).isNotEmpty
      ? asAsList(raw['external_refs'])
      : asAsList(raw['externalRefs']);
  final eventsList = asAsList(raw['events']);

  final evidencePhotos = asAsList(raw['evidence'])
      .map((e) => (e['media_ref'] ?? '').toString())
      .where((s) => s.isNotEmpty)
      .toList(growable: false);

  final timelineSteps = eventsList.map((ev) {
    return ClaimTimelineStep(
      title: (ev['event_type'] ?? 'Pembaruan Kasus').toString(),
      actorLabel: (ev['actor_kind'] ?? 'Sistem').toString(),
      timestampLabel: formatAsTimestamp(ev['occurred_at'] ?? ev['created_at']),
      note: (ev['reason'] ?? '-').toString(),
      isCompleted: true,
    );
  }).toList(growable: false);

  SolutionProposalModel? proposal;
  if (propMap.isNotEmpty && propMap['id'] != null) {
    proposal = SolutionProposalModel(
      id: propMap['id'].toString(),
      proposedSolution: parseSolutionType(propMap['solution_code']?.toString()),
      partnerNote: (propMap['reason'] ?? propMap['partner_note'] ?? '-').toString(),
      proposedAmountIdr: asAsInt(propMap['proposed_amount_idr']),
      customerDecision: propMap['customer_decision']?.toString(),
    );
  }

  PhysicalReturnInfoModel? physicalReturn;
  if (returnInstr.isNotEmpty || shippingExp.isNotEmpty) {
    physicalReturn = PhysicalReturnInfoModel(
      returnAddress: returnInstr['return_address']?.toString(),
      recipientName: returnInstr['recipient_name']?.toString(),
      recipientPhone: returnInstr['recipient_phone']?.toString(),
      packagingInstructions: returnInstr['packaging_instructions']?.toString(),
      shippingExpenses: shippingExp.isEmpty
          ? null
          : ShippingExpensesModel(
              initialShippingIdr: asAsInt(shippingExp['initial_shipping_idr']),
              returnShippingIdr: asAsInt(shippingExp['return_shipping_idr']),
              replacementShippingIdr: asAsInt(shippingExp['replacement_shipping_idr']),
              returnShippingStatus:
                  (shippingExp['return_shipping_status'] ?? 'DITANGGUNG_PENJUAL').toString(),
            ),
    );
  }

  final itemQty = items.fold<int>(
    0,
    (sum, item) => sum + asAsInt(item['quantity_requested'], 1),
  );
  final itemTitle =
      (catalogSnap['title'] ?? catalogSnap['name'] ?? raw['case_type'] ?? 'Kasus Purnajual')
          .toString();

  final warrantyRef = externalRefs.cast<Map<String, dynamic>?>().firstWhere(
        (r) => (r?['purpose'] ?? '').toString().trim().toUpperCase() == 'WARRANTY_JOB',
        orElse: () => null,
      );
  final agreedSolution = (raw['agreed_solution'] ?? '').toString().trim().toUpperCase();
  final resolutionSolution = (resolution['solution_code'] ?? '').toString().trim().toUpperCase();
  final isReworkCase = warrantyJobMap.isNotEmpty ||
      agreedSolution == 'REWORK' ||
      resolutionSolution == 'REWORK' ||
      warrantyRef != null;

  ReworkJobTrackerModel? reworkJobInfo;
  if (isReworkCase) {
    final acceptEvent = eventsList.cast<Map<String, dynamic>?>().firstWhere(
          (ev) {
            final t = (ev?['event_type'] ?? '').toString().trim().toUpperCase();
            return t == 'DECISION_ACCEPT_INITIAL' || t == 'ACCEPT_INITIAL';
          },
          orElse: () => null,
        );
    final acceptReason = (acceptEvent?['reason'] ?? raw['reject_reason'] ?? '').toString();
    var extractedWorker =
        (warrantyJobMap['worker_name'] ?? 'Teknisi Resmi Mitra').toString();
    var extractedSchedule =
        (warrantyJobMap['scheduled_date'] ?? 'Sesuai jadwal perbaikan garansi').toString();
    var extractedNotes = (warrantyJobMap['notes'] ?? '').toString().trim();

    if (acceptReason.contains('dijadwalkan pada')) {
      final match = RegExp(
        r'dijadwalkan pada (.*?)\s*\((.*?)\)(?:\.\s*Catatan:\s*(.*))?',
        caseSensitive: false,
      ).firstMatch(acceptReason);
      if (match != null) {
        final sched = match.group(1)?.trim() ?? '';
        final wrk = match.group(2)?.trim() ?? '';
        final note = match.group(3)?.trim() ?? '';
        if (sched.isNotEmpty) extractedSchedule = sched;
        if (wrk.isNotEmpty) extractedWorker = wrk;
        if (extractedNotes.isEmpty && note.isNotEmpty && note != '-') {
          extractedNotes = note;
        }
      }
    }

    final extStatus = (warrantyJobMap['operational_status'] ??
            warrantyJobMap['status'] ??
            warrantyRef?['external_status'] ??
            '')
        .toString()
        .trim()
        .toUpperCase();
    final mainStatusUpper = (raw['main_status'] ?? '').toString().trim().toUpperCase();
    final mappedStatus = (extStatus == 'DONE' ||
            extStatus == 'COMPLETED' ||
            mainStatusUpper == 'COMPLETED')
        ? 'DONE'
        : (extStatus == 'IN_PROGRESS' ||
                extStatus == 'OTW' ||
                extStatus == 'ACCEPTED')
            ? extStatus
            : 'ASSIGNED';

    String? rawEvidence;
    final fromWarrantyJob =
        (warrantyJobMap['completion_evidence'] ?? '').toString().trim();
    final fromResolution =
        (resolution['evidence_ref'] ?? resolution['completion_evidence_ref'] ?? '')
            .toString()
            .trim();
    if (fromWarrantyJob.isNotEmpty) {
      rawEvidence = fromWarrantyJob;
    } else if (fromResolution.isNotEmpty) {
      rawEvidence = fromResolution;
    } else {
      for (final ev in eventsList) {
        final evType = (ev['event_type'] ?? '').toString().trim().toUpperCase();
        final dataJson = asAsMap(ev['data_json']);
        final evEvidence =
            (dataJson['completion_evidence'] ?? dataJson['evidence_ref'] ?? '')
                .toString()
                .trim();
        if (evEvidence.isNotEmpty &&
            (evType == 'EXTERNAL_STATUS_UPDATED' || evType.contains('COMPLETE') || true)) {
          rawEvidence = evEvidence;
          break;
        }
      }
    }

    String? completionPhotoRef;
    String? completionNote = extractedNotes.isNotEmpty ? extractedNotes : null;
    if (rawEvidence != null && rawEvidence.isNotEmpty) {
      final parsed = _parseReworkEvidence(rawEvidence);
      if (parsed.$1 != null) {
        completionPhotoRef = parsed.$1;
      }
      if (parsed.$2 != null &&
          parsed.$2!.isNotEmpty &&
          parsed.$2 != 'CUSTOMER_VERIFIED_COMPLETION') {
        completionNote = parsed.$2;
      }
    }

    reworkJobInfo = ReworkJobTrackerModel(
      status: mappedStatus,
      schedule: extractedSchedule,
      technicianName: extractedWorker,
      technicianPhone:
          (warrantyJobMap['worker_phone'] ?? '+62 819-6677-889').toString(),
      completionNote: completionNote,
      completionPhotoRef: completionPhotoRef,
      jobTitle:
          (warrantyJobMap['job_title'] ?? 'Klaim Garansi — $itemTitle').toString(),
    );
  }

  return WarrantyClaimCaseModel(
    id: (raw['id'] ?? '').toString(),
    caseNumber: (raw['case_number'] ?? raw['id'] ?? '-').toString(),
    warrantyId: raw['entitlement_id']?.toString(),
    orderId: (raw['source_order_id'] ?? '').toString(),
    orderNumber: (raw['source_order_number'] ?? raw['source_order_id'] ?? '-').toString(),
    itemTitle: itemTitle,
    partnerName: (raw['organization_name'] ?? raw['owner_org_id'] ?? 'Mitra SERVIO').toString(),
    category: parseAsCategory(
      raw['source_order_kind']?.toString(),
      caseType: raw['case_type']?.toString(),
    ),
    status: parseAsMainStatus(raw['main_status']?.toString(), raw['substate']?.toString()),
    chosenSolution: parseSolutionType(
      (raw['agreed_solution'] ?? raw['initial_solution'])?.toString(),
    ),
    selectedReason: (raw['reason_code'] ?? '-').toString(),
    description: (raw['description'] ?? '-').toString(),
    claimedQuantity: itemQty > 0 ? itemQty : 1,
    claimAmountIdr: asAsInt(resolution['refund_amount_idr'] ?? catalogSnap['unit_price_idr']),
    isSlaOverdue: (raw['response_state'] ?? '').toString().toUpperCase() == 'OVERDUE',
    slaCountdownLabel: (raw['response_state'] ?? '').toString().toUpperCase() == 'OVERDUE'
        ? 'Melebihi batas SLA 72 jam'
        : 'Menunggu tanggapan mitra',
    escalatedToSupport:
        (raw['support_ticket_ref'] ?? '').toString().trim().isNotEmpty,
    supportReportReason: raw['support_ticket_ref']?.toString(),
    rejectionReason: raw['reject_reason']?.toString(),
    evidencePhotos: evidencePhotos,
    timelineSteps: timelineSteps,
    proposal: proposal,
    returnCourierName: returnShip['courier_name']?.toString(),
    returnTrackingNumber: returnShip['tracking_number']?.toString(),
    returnClaimedFee: asAsInt(returnShip['shipping_fee_paid_idr']),
    returnShippingReceiptRef: returnShip['shipping_receipt_ref']?.toString(),
    returnFeeProofRef: returnShip['fee_payment_proof_ref']?.toString(),
    returnCustomerNotes: returnShip['customer_notes']?.toString(),
    reworkJobInfo: reworkJobInfo,
    physicalReturnInfo: physicalReturn,
  );
}

(String?, String?) _parseReworkEvidence(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return (null, null);
  bool isMediaRef(String s) {
    final lower = s.toLowerCase();
    return lower.startsWith('http://') ||
        lower.startsWith('https://') ||
        lower.startsWith('/storage/') ||
        lower.startsWith('/api/') ||
        lower.startsWith('data:image/');
  }

  if (trimmed.contains(' | ')) {
    final parts = trimmed.split(' | ');
    final candidate = parts.first.trim();
    if (isMediaRef(candidate)) {
      final rest = parts.sublist(1).join(' | ').trim();
      return (candidate, rest.isEmpty ? null : rest);
    }
  }
  if (isMediaRef(trimmed)) {
    return (trimmed, null);
  }
  return (null, trimmed);
}

ReturnShipmentModel? mapCaseToReturnShipment(Map<String, dynamic> rawCase) {
  if ((rawCase['case_type'] ?? '').toString().toUpperCase() != 'GOODS_RETURN' &&
      asAsMap(rawCase['return_shipment']).isEmpty &&
      asAsMap(rawCase['return_instruction']).isEmpty) {
    return null;
  }
  final mappedCase = mapAfterSalesCase(rawCase);
  final instr = asAsMap(rawCase['return_instruction']);
  return ReturnShipmentModel(
    id: mappedCase.id,
    returnNumber: mappedCase.caseNumber,
    orderId: mappedCase.orderId,
    orderNumber: mappedCase.orderNumber,
    itemTitle: mappedCase.itemTitle,
    status: parseReturnShipmentStatus(rawCase['main_status']?.toString(), rawCase),
    warehouseAddress: (instr['return_address'] ?? 'Gudang Mitra SERVIO').toString(),
    refundAmount: mappedCase.claimAmountIdr,
    qcSummary: mappedCase.description,
    courierName: mappedCase.returnCourierName,
    trackingNumber: mappedCase.returnTrackingNumber,
    reason: mappedCase.selectedReason,
    description: mappedCase.description,
    claimedFee: mappedCase.returnClaimedFee,
    shippingReceiptRef: mappedCase.returnShippingReceiptRef,
    feeProofRef: mappedCase.returnFeeProofRef,
    customerNotes: mappedCase.returnCustomerNotes,
    rejectionReason: mappedCase.rejectionReason,
    resolutionType: mappedCase.chosenSolution.code,
    shippingExpenses: mappedCase.physicalReturnInfo?.shippingExpenses,
  );
}

OrderReviewRecordModel mapReviewSubmission(Map<String, dynamic> raw) {
  final sourceKind = (raw['source_kind'] ?? 'GOODS').toString().toUpperCase();
  final orderId = (raw['source_order_id'] ?? raw['order_id'] ?? '').toString();
  final entries = asAsList(raw['entries']);

  int itemRating = 0;
  int partnerRating = 0;
  int techRating = 0;
  String comment = '';
  String? reply;

  for (final e in entries) {
    final targetType = (e['target_type'] ?? '').toString().toUpperCase();
    final rating = asAsInt(e['rating']);
    final text = (e['text'] ?? e['comment'] ?? '').toString().trim();
    if (comment.isEmpty && text.isNotEmpty) {
      comment = text;
    }
    if (reply == null && e['reply'] is Map && e['reply']['reply_text'] != null) {
      reply = e['reply']['reply_text'].toString();
    }
    if (targetType == 'PRODUCT' || targetType == 'SERVICE') {
      itemRating = rating;
    } else if (targetType == 'MERCHANT' || targetType == 'PROVIDER') {
      partnerRating = rating;
    } else if (targetType == 'WORKER') {
      techRating = rating;
    }
  }

  return OrderReviewRecordModel(
    orderId: orderId,
    orderNumber: (raw['order_number'] ?? '#$orderId').toString(),
    title: (raw['title'] ?? 'Pesanan Selesai SERVIO').toString(),
    partnerName: (raw['partner_name'] ?? 'Mitra Resmi SERVIO').toString(),
    technicianName: techRating > 0 ? 'Teknisi SERVIO' : null,
    isServiceOrder: sourceKind == 'SERVICE',
    isSubmitted: entries.isNotEmpty || raw['submitted_at'] != null,
    itemRating: itemRating,
    partnerRating: partnerRating,
    technicianRating: techRating,
    comment: comment,
    partnerReply: reply,
    submittedAtLabel: formatAsTimestamp(raw['submitted_at'] ?? raw['created_at']),
  );
}
