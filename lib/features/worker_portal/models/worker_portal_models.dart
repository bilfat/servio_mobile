import 'worker_portal_enums.dart';

export 'package:servio_mobile/features/service_orders/models/service_cycle_doc_models.dart'
    show WorkerFollowUpDraftModel;

/// Mandatory preset options for Worker assignment rejection & field issue modals.
class WorkerFormPresets {
  const WorkerFormPresets._();

  static const List<String> rejectReasons = [
    'Jadwal bentrok dengan pekerjaan lain',
    'Keahlian atau perlengkapan tidak sesuai dengan keluhan pelanggan',
    'Jarak lokasi / kendala transportasi di luar jangkauan operasional',
    'Kondisi darurat operasional / kesehatan',
    'Lainnya',
  ];

  static const List<String> reworkPhotoPresets = [
    'rework_ac_normal_13c.jpg',
    'rework_flare_kering.jpg',
    'rework_pcb_terkalibrasi.jpg',
  ];

  static const List<String> issueKinds = [
    'Kendala Pembayaran di Lokasi',
    'Pelanggan Tidak di Tempat',
    'Kerusakan di Luar Lingkup',
    'Sparepart Wajib Tidak Tersedia',
  ];
}

/// Warranty rework job (Rp 0) assigned to a Worker (`WORK-02`).
class WorkerWarrantyReworkModel {
  const WorkerWarrantyReworkModel({
    required this.id,
    required this.caseNumber,
    required this.sourceOrderId,
    required this.orderNumber,
    required this.serviceTitle,
    required this.customerName,
    required this.customerPhone,
    this.customerId,
    required this.providerName,
    required this.addressStreet,
    required this.cityLabel,
    required this.scheduleDateLabel,
    required this.scheduleTimeLabel,
    required this.isScheduledToday,
    required this.submittedDateLabel,
    required this.complaintText,
    required this.evidencePhotos,
    required this.providerInstructions,
    required this.status,
    this.completionPhoto,
    this.completionNote,
    this.issueReason,
    this.requestedSolution = 'REWORK',
    String? claimMainStatus,
    this.workerName = 'Ahmad Teknisi',
    this.slaDeadlineAtLabel,
    this.updatedAtLabel,
  }) : claimMainStatus =
           claimMainStatus ??
           (status == WorkerReworkStatus.done ? 'COMPLETED' : 'IN_RESOLUTION');

  final String id;
  final String caseNumber;
  final String sourceOrderId;
  final String orderNumber;
  final String serviceTitle;
  final String customerName;
  final String customerPhone;
  final String? customerId;
  final String providerName;
  final String addressStreet;
  final String cityLabel;
  final String scheduleDateLabel;
  final String scheduleTimeLabel;
  final bool isScheduledToday;
  final String submittedDateLabel;
  final String complaintText;
  final List<String> evidencePhotos;
  final String providerInstructions;
  final WorkerReworkStatus status;
  final String? completionPhoto;
  final String? completionNote;
  final String? issueReason;
  final String requestedSolution;
  final String claimMainStatus;
  final String workerName;
  final String? slaDeadlineAtLabel;
  final String? updatedAtLabel;

  WorkerWarrantyReworkModel copyWith({
    WorkerReworkStatus? status,
    String? completionPhoto,
    String? completionNote,
    String? issueReason,
    String? requestedSolution,
    String? claimMainStatus,
    String? workerName,
    String? slaDeadlineAtLabel,
    String? updatedAtLabel,
  }) {
    final nextStatus = status ?? this.status;
    final resolvedClaimMainStatus =
        claimMainStatus ??
        (nextStatus == WorkerReworkStatus.done
            ? 'COMPLETED'
            : this.claimMainStatus);
    return WorkerWarrantyReworkModel(
      id: id,
      caseNumber: caseNumber,
      sourceOrderId: sourceOrderId,
      orderNumber: orderNumber,
      serviceTitle: serviceTitle,
      customerName: customerName,
      customerPhone: customerPhone,
      customerId: customerId,
      providerName: providerName,
      addressStreet: addressStreet,
      cityLabel: cityLabel,
      scheduleDateLabel: scheduleDateLabel,
      scheduleTimeLabel: scheduleTimeLabel,
      isScheduledToday: isScheduledToday,
      submittedDateLabel: submittedDateLabel,
      complaintText: complaintText,
      evidencePhotos: evidencePhotos,
      providerInstructions: providerInstructions,
      status: nextStatus,
      completionPhoto: completionPhoto ?? this.completionPhoto,
      completionNote: completionNote ?? this.completionNote,
      issueReason: issueReason ?? this.issueReason,
      requestedSolution: requestedSolution ?? this.requestedSolution,
      claimMainStatus: resolvedClaimMainStatus,
      workerName: workerName ?? this.workerName,
      slaDeadlineAtLabel: slaDeadlineAtLabel ?? this.slaDeadlineAtLabel,
      updatedAtLabel: updatedAtLabel ?? this.updatedAtLabel,
    );
  }
}

/// Notification item inside Worker Notification screen (`WORK-06`).
class WorkerNotificationItem {
  const WorkerNotificationItem({
    required this.id,
    required this.category,
    required this.title,
    required this.summary,
    required this.timestampLabel,
    required this.targetJobId,
    this.badgeLabel,
    this.isRead = false,
  });

  final String id;
  final WorkerNotificationCategory category;
  final String title;
  final String summary;
  final String timestampLabel;
  final String targetJobId;
  final String? badgeLabel;
  final bool isRead;

  WorkerNotificationItem copyWith({bool? isRead}) {
    return WorkerNotificationItem(
      id: id,
      category: category,
      title: title,
      summary: summary,
      timestampLabel: timestampLabel,
      targetJobId: targetJobId,
      badgeLabel: badgeLabel,
      isRead: isRead ?? this.isRead,
    );
  }
}

/// Accordion entry for one of the 8 SOP steps in `/worker/guide` (`WORK-05`).
class WorkerSopStepModel {
  const WorkerSopStepModel({
    required this.stepNumber,
    required this.stageCode,
    required this.title,
    required this.purpose,
    required this.requiredContext,
    required this.realExample,
    required this.absoluteRule,
    required this.actions,
    required this.prohibitions,
    required this.dashboardActionLabel,
    required this.nextStepHint,
    required this.expertTip,
    this.exampleContext = const <String, String>{},
    this.aftermath = '',
    this.specialSopRules = const <String>[],
  });

  final int stepNumber;
  final String stageCode;
  final String title;
  final String purpose;
  final String requiredContext;
  final String realExample;
  final String absoluteRule;
  final List<String> actions;
  final List<String> prohibitions;
  final String dashboardActionLabel;
  final String nextStepHint;
  final String expertTip;
  final Map<String, String> exampleContext;
  final String aftermath;
  final List<String> specialSopRules;
}

/// GPS telemetry simulation state on Worker Profile Hub (`WORK-05`).
class WorkerGpsTelemetryState {
  const WorkerGpsTelemetryState({
    required this.isActive,
    required this.coordinateLabel,
    required this.accuracyMeters,
    required this.lastUpdatedLabel,
    required this.statusCode,
    required this.sharedWithOrgName,
    this.lastAddress = 'Jakarta Selatan',
  });

  final bool isActive;
  final String coordinateLabel;
  final int accuracyMeters;
  final String lastUpdatedLabel;
  final String statusCode;
  final String sharedWithOrgName;
  final String lastAddress;

  WorkerGpsTelemetryState copyWith({
    bool? isActive,
    String? coordinateLabel,
    int? accuracyMeters,
    String? lastUpdatedLabel,
    String? statusCode,
    String? lastAddress,
  }) {
    return WorkerGpsTelemetryState(
      isActive: isActive ?? this.isActive,
      coordinateLabel: coordinateLabel ?? this.coordinateLabel,
      accuracyMeters: accuracyMeters ?? this.accuracyMeters,
      lastUpdatedLabel: lastUpdatedLabel ?? this.lastUpdatedLabel,
      statusCode: statusCode ?? this.statusCode,
      sharedWithOrgName: sharedWithOrgName,
      lastAddress: lastAddress ?? this.lastAddress,
    );
  }
}

/// Operational shift check-in state for Worker Portal.
class WorkerOperationalAlertState {
  const WorkerOperationalAlertState({
    this.lastCheckInLabel,
  });

  final String? lastCheckInLabel;

  bool get isCheckedIn => lastCheckInLabel != null;

  WorkerOperationalAlertState copyWith({
    String? lastCheckInLabel,
    bool clearCheckIn = false,
  }) {
    return WorkerOperationalAlertState(
      lastCheckInLabel: clearCheckIn
          ? null
          : (lastCheckInLabel ?? this.lastCheckInLabel),
    );
  }
}

/// Interactive SOP step item for Legacy (`SRV-*`/`SC-*`/`WRK-*`) Workspace.
class WorkerLegacySopStep {
  const WorkerLegacySopStep({
    required this.id,
    required this.title,
    required this.description,
    this.requiresPhoto = false,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final String description;
  final bool requiresPhoto;
  final bool isCompleted;

  WorkerLegacySopStep copyWith({bool? isCompleted}) {
    return WorkerLegacySopStep(
      id: id,
      title: title,
      description: description,
      requiresPhoto: requiresPhoto,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

/// Sparepart sourcing branch choices inside `WorkerDiagnosisDecisionSheet`.
enum LegacySparepartChoice {
  none('Tidak Diperlukan', 'Hanya pembersihan / perbaikan setting'),
  providerOwned('Provider Punya Sparepart', 'Material resmi dari bengkel mitra'),
  partnerStore('Cari dari Toko Partner', 'Pengadaan via toko rekanan terdekat'),
  customerSelfPurchase(
    'Customer Beli Sendiri',
    'Klien membeli mandiri di luar platform',
  ),
  customerOwned(
    'Customer Sudah Punya Part',
    'Klien menyimpan suku cadang eksisting',
  );

  const LegacySparepartChoice(this.title, this.subtitle);

  final String title;
  final String subtitle;
}

/// Additional scope work line item inside `WorkerDiagnosisDecisionSheet`.
class WorkerLegacyAdditionalWorkLine {
  const WorkerLegacyAdditionalWorkLine({
    required this.id,
    required this.title,
    required this.price,
  });

  final String id;
  final String title;
  final int price;
}

/// Persisted Legacy Decision Workspace state per job (`SRV-*`/`SC-*`/`WRK-*`).
class WorkerLegacyDecisionSnapshot {
  const WorkerLegacyDecisionSnapshot({
    this.presenceMode = 'PRESENT',
    this.additionalItems = const <WorkerLegacyAdditionalWorkLine>[],
    this.providerAuthStatus = 'NOT_REQUIRED',
    this.sparepartChoice = LegacySparepartChoice.providerOwned,
    this.isMandatory = true,
    this.partnerActionDone = false,
  });

  final String presenceMode;
  final List<WorkerLegacyAdditionalWorkLine> additionalItems;
  final String providerAuthStatus;
  final LegacySparepartChoice sparepartChoice;
  final bool isMandatory;
  final bool partnerActionDone;

  int get additionalTotal =>
      additionalItems.fold<int>(0, (sum, item) => sum + item.price);

  bool get requiresProviderAuth => additionalTotal > 100000;

  WorkerLegacyDecisionSnapshot copyWith({
    String? presenceMode,
    List<WorkerLegacyAdditionalWorkLine>? additionalItems,
    String? providerAuthStatus,
    LegacySparepartChoice? sparepartChoice,
    bool? isMandatory,
    bool? partnerActionDone,
  }) {
    return WorkerLegacyDecisionSnapshot(
      presenceMode: presenceMode ?? this.presenceMode,
      additionalItems: additionalItems ?? this.additionalItems,
      providerAuthStatus: providerAuthStatus ?? this.providerAuthStatus,
      sparepartChoice: sparepartChoice ?? this.sparepartChoice,
      isMandatory: isMandatory ?? this.isMandatory,
      partnerActionDone: partnerActionDone ?? this.partnerActionDone,
    );
  }
}

/// Persisted operational field issue record reported from any active stage.
class WorkerFieldIssueNote {
  const WorkerFieldIssueNote({
    required this.issueKind,
    required this.description,
    required this.reportedAtLabel,
  });

  final String issueKind;
  final String description;
  final String reportedAtLabel;
}



