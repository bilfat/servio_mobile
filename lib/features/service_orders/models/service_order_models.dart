import 'service_cycle_doc_models.dart';
import 'service_order_enums.dart';

export 'service_cycle_doc_models.dart';

/// Labor / work task line item produced during technician diagnosis.
class ServiceOrderWorkItem {
  const ServiceOrderWorkItem({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    this.estimatedMinutes = 30,
  });

  final String id;
  final String title;
  final String description;
  final int price;
  final int estimatedMinutes;

  ServiceOrderWorkItem copyWith({
    String? title,
    String? description,
    int? price,
    int? estimatedMinutes,
  }) {
    return ServiceOrderWorkItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
    );
  }
}

/// Sparepart line item whose effective unit price becomes `0` when [source] is [SparepartSource.customerOwn].
class ServiceOrderSparepartItem {
  const ServiceOrderSparepartItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.quantity,
    required this.baseUnitPrice,
    required this.source,
    this.linkedProductId,
    this.notes,
  });

  final String id;
  final String name;
  final String sku;
  final int quantity;
  final int baseUnitPrice;
  final SparepartSource source;
  final String? linkedProductId;
  final String? notes;

  int get effectiveUnitPrice =>
      source == SparepartSource.customerOwn ? 0 : baseUnitPrice;

  int get lineTotal => effectiveUnitPrice * quantity;

  ServiceOrderSparepartItem copyWith({
    int? quantity,
    int? baseUnitPrice,
    SparepartSource? source,
    String? linkedProductId,
    String? notes,
  }) {
    return ServiceOrderSparepartItem(
      id: id,
      name: name,
      sku: sku,
      quantity: quantity ?? this.quantity,
      baseUnitPrice: baseUnitPrice ?? this.baseUnitPrice,
      source: source ?? this.source,
      linkedProductId: linkedProductId ?? this.linkedProductId,
      notes: notes ?? this.notes,
    );
  }
}

/// Versioned technician diagnosis & itemized cost proposal (`DiagnosisReviewModal`).
class ServiceOrderDiagnosis {
  const ServiceOrderDiagnosis({
    required this.version,
    required this.findings,
    required this.rootCause,
    required this.recommendedActions,
    required this.damagePhotoLabels,
    required this.workItems,
    required this.spareparts,
    this.rejectReason,
  });

  final int version;
  final String findings;
  final String rootCause;
  final List<String> recommendedActions;
  final List<String> damagePhotoLabels;
  final List<ServiceOrderWorkItem> workItems;
  final List<ServiceOrderSparepartItem> spareparts;
  final String? rejectReason;

  int get workSubtotal =>
      workItems.fold<int>(0, (sum, item) => sum + item.price);

  int get sparepartSubtotal =>
      spareparts.fold<int>(0, (sum, item) => sum + item.lineTotal);

  int get totalAmount => workSubtotal + sparepartSubtotal;

  ServiceOrderDiagnosis copyWith({
    int? version,
    String? findings,
    String? rootCause,
    List<String>? recommendedActions,
    List<String>? damagePhotoLabels,
    List<ServiceOrderWorkItem>? workItems,
    List<ServiceOrderSparepartItem>? spareparts,
    String? rejectReason,
    bool clearRejectReason = false,
  }) {
    return ServiceOrderDiagnosis(
      version: version ?? this.version,
      findings: findings ?? this.findings,
      rootCause: rootCause ?? this.rootCause,
      recommendedActions: recommendedActions ?? this.recommendedActions,
      damagePhotoLabels: damagePhotoLabels ?? this.damagePhotoLabels,
      workItems: workItems ?? this.workItems,
      spareparts: spareparts ?? this.spareparts,
      rejectReason: clearRejectReason
          ? null
          : (rejectReason ?? this.rejectReason),
    );
  }
}

/// Audit log entry displayed in `ServiceTimelineCard` & `OrderActivityHistoryModal`.
class ServiceOrderTimelineEvent {
  const ServiceOrderTimelineEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.timestampLabel,
    required this.actor,
    this.subStatus,
    this.isCompleted = true,
  });

  final String id;
  final String title;
  final String description;
  final String timestampLabel;
  final String actor;
  final ServiceOrderSubStatus? subStatus;
  final bool isCompleted;
}

/// Primary `05B` Service Order domain model shared across Booking, Orders Hub, Detail, Tracking & Payment.
class ServiceOrderModel {
  const ServiceOrderModel({
    required this.id,
    required this.orderNumber,
    required this.mainStatus,
    required this.subStatus,
    required this.serviceId,
    required this.serviceTitle,
    required this.providerId,
    required this.providerName,
    this.workerName,
    this.workerPhone,
    this.workerRating,
    required this.brand,
    required this.issueDetails,
    this.attachmentNames = const <String>[],
    required this.addressStreet,
    this.addressNotes = '',
    required this.cityCode,
    required this.cityLabel,
    required this.scheduleMode,
    required this.scheduledDateLabel,
    required this.scheduledTimeLabel,
    required this.surveyFee,
    this.platformFee = 0,
    this.discountAmount = 0,
    this.paymentMethod,
    this.isSurveyPaid = false,
    this.isExecutionPaid = false,
    this.paymentDeadline,
    this.trackingActive = false,
    this.trackingStatus = TrackingStatus.inactive,
    this.trackingEtaMinutes = 0,
    this.trackingDistanceKm = 0.0,
    this.trackingLastUpdatedLabel = 'Baru saja',
    this.trackingLat = -6.2615,
    this.trackingLng = 106.8106,
    this.isTelemetryStale = false,
    this.proposedDateLabel,
    this.proposedTimeLabel,
    this.rescheduleReason,
    this.diagnosis,
    this.proof,
    this.timeline = const <ServiceOrderTimelineEvent>[],
    this.providerDecisionStatus = 'PENDING',
    this.customerRating,
    this.customerReview,
    this.customerProviderRating,
    this.customerWorkerRating,
    this.customerProviderReview,
    this.customerWorkerReview,
    this.customerReviewTags = const <String>[],
    this.customerReviewPhotos = const <String>[],
    this.customerReviewedAtLabel,
    this.partnerReviewReply,
    this.partnerReviewReplyAtLabel,
    this.warrantyClaimId,
    this.cancelReason,
    this.warrantyDays = 30,
    this.createdAtLabel = 'Hari ini',
    this.rebookFromOrderId,
  });

  final String id;
  final String orderNumber;
  final ServiceOrderMainStatus mainStatus;
  final ServiceOrderSubStatus subStatus;
  final String serviceId;
  final String serviceTitle;
  final String providerId;
  final String providerName;
  final String? workerName;
  final String? workerPhone;
  final double? workerRating;
  final String brand;
  final String issueDetails;
  final List<String> attachmentNames;
  final String addressStreet;
  final String addressNotes;
  final String cityCode;
  final String cityLabel;
  final String scheduleMode;
  final String scheduledDateLabel;
  final String scheduledTimeLabel;
  final int surveyFee;
  final int platformFee;
  final int discountAmount;
  final ServicePaymentMethod? paymentMethod;
  final bool isSurveyPaid;
  final bool isExecutionPaid;
  final DateTime? paymentDeadline;
  final bool trackingActive;
  final TrackingStatus trackingStatus;
  final int trackingEtaMinutes;
  final double trackingDistanceKm;
  final String trackingLastUpdatedLabel;
  final double trackingLat;
  final double trackingLng;
  final bool isTelemetryStale;
  final String? proposedDateLabel;
  final String? proposedTimeLabel;
  final String? rescheduleReason;
  final ServiceOrderDiagnosis? diagnosis;
  final ServiceOrderProof? proof;
  final List<ServiceOrderTimelineEvent> timeline;
  final String providerDecisionStatus;
  final int? customerRating;
  final String? customerReview;
  final int? customerProviderRating;
  final int? customerWorkerRating;
  final String? customerProviderReview;
  final String? customerWorkerReview;
  final List<String> customerReviewTags;
  final List<String> customerReviewPhotos;
  final String? customerReviewedAtLabel;
  final String? partnerReviewReply;
  final String? partnerReviewReplyAtLabel;
  final String? warrantyClaimId;
  final String? cancelReason;
  final int warrantyDays;
  final String createdAtLabel;
  final String? rebookFromOrderId;

  int get workTotal => diagnosis?.workSubtotal ?? 0;
  int get sparepartTotal => diagnosis?.sparepartSubtotal ?? 0;
  int get executionGrossTotal => diagnosis?.totalAmount ?? 0;

  int get surveyDeduction =>
      (diagnosis != null && isSurveyPaid && surveyFee > 0) ? surveyFee : 0;

  int get remainingExecutionPayable {
    final raw =
        executionGrossTotal + platformFee - discountAmount - surveyDeduction;
    return raw < 0 ? 0 : raw;
  }

  int get grandTotal {
    final base = diagnosis != null ? executionGrossTotal : surveyFee;
    final raw = base + platformFee - discountAmount;
    return raw < 0 ? 0 : raw;
  }

  bool get isReviewed => customerRating != null;

  ServiceOrderStage get currentStage => ServiceOrderStage.resolve(
    subStatus,
    isCancelled: mainStatus == ServiceOrderMainStatus.cancelled,
  );

  ServiceOrderModel copyWith({
    ServiceOrderMainStatus? mainStatus,
    ServiceOrderSubStatus? subStatus,
    String? scheduledDateLabel,
    String? scheduledTimeLabel,
    String? workerName,
    String? workerPhone,
    double? workerRating,
    ServicePaymentMethod? paymentMethod,
    bool? isSurveyPaid,
    bool? isExecutionPaid,
    DateTime? paymentDeadline,
    bool clearPaymentDeadline = false,
    bool? trackingActive,
    TrackingStatus? trackingStatus,
    int? trackingEtaMinutes,
    double? trackingDistanceKm,
    String? trackingLastUpdatedLabel,
    double? trackingLat,
    double? trackingLng,
    bool? isTelemetryStale,
    String? proposedDateLabel,
    String? proposedTimeLabel,
    String? rescheduleReason,
    bool clearRescheduleProposal = false,
    ServiceOrderDiagnosis? diagnosis,
    ServiceOrderProof? proof,
    List<ServiceOrderTimelineEvent>? timeline,
    String? providerDecisionStatus,
    int? customerRating,
    String? customerReview,
    int? customerProviderRating,
    int? customerWorkerRating,
    String? customerProviderReview,
    String? customerWorkerReview,
    List<String>? customerReviewTags,
    List<String>? customerReviewPhotos,
    String? customerReviewedAtLabel,
    String? partnerReviewReply,
    String? partnerReviewReplyAtLabel,
    String? warrantyClaimId,
    String? cancelReason,
  }) {
    return ServiceOrderModel(
      id: id,
      orderNumber: orderNumber,
      mainStatus: mainStatus ?? this.mainStatus,
      subStatus: subStatus ?? this.subStatus,
      serviceId: serviceId,
      serviceTitle: serviceTitle,
      providerId: providerId,
      providerName: providerName,
      workerName: workerName ?? this.workerName,
      workerPhone: workerPhone ?? this.workerPhone,
      workerRating: workerRating ?? this.workerRating,
      brand: brand,
      issueDetails: issueDetails,
      attachmentNames: attachmentNames,
      addressStreet: addressStreet,
      addressNotes: addressNotes,
      cityCode: cityCode,
      cityLabel: cityLabel,
      scheduleMode: scheduleMode,
      scheduledDateLabel: scheduledDateLabel ?? this.scheduledDateLabel,
      scheduledTimeLabel: scheduledTimeLabel ?? this.scheduledTimeLabel,
      surveyFee: surveyFee,
      platformFee: platformFee,
      discountAmount: discountAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isSurveyPaid: isSurveyPaid ?? this.isSurveyPaid,
      isExecutionPaid: isExecutionPaid ?? this.isExecutionPaid,
      paymentDeadline: clearPaymentDeadline
          ? null
          : (paymentDeadline ?? this.paymentDeadline),
      trackingActive: trackingActive ?? this.trackingActive,
      trackingStatus: trackingStatus ?? this.trackingStatus,
      trackingEtaMinutes: trackingEtaMinutes ?? this.trackingEtaMinutes,
      trackingDistanceKm: trackingDistanceKm ?? this.trackingDistanceKm,
      trackingLastUpdatedLabel:
          trackingLastUpdatedLabel ?? this.trackingLastUpdatedLabel,
      trackingLat: trackingLat ?? this.trackingLat,
      trackingLng: trackingLng ?? this.trackingLng,
      isTelemetryStale: isTelemetryStale ?? this.isTelemetryStale,
      proposedDateLabel: clearRescheduleProposal
          ? null
          : (proposedDateLabel ?? this.proposedDateLabel),
      proposedTimeLabel: clearRescheduleProposal
          ? null
          : (proposedTimeLabel ?? this.proposedTimeLabel),
      rescheduleReason: clearRescheduleProposal
          ? null
          : (rescheduleReason ?? this.rescheduleReason),
      diagnosis: diagnosis ?? this.diagnosis,
      proof: proof ?? this.proof,
      timeline: timeline ?? this.timeline,
      providerDecisionStatus:
          providerDecisionStatus ?? this.providerDecisionStatus,
      customerRating: customerRating ?? this.customerRating,
      customerReview: customerReview ?? this.customerReview,
      customerProviderRating:
          customerProviderRating ?? this.customerProviderRating,
      customerWorkerRating: customerWorkerRating ?? this.customerWorkerRating,
      customerProviderReview:
          customerProviderReview ?? this.customerProviderReview,
      customerWorkerReview: customerWorkerReview ?? this.customerWorkerReview,
      customerReviewTags: customerReviewTags ?? this.customerReviewTags,
      customerReviewPhotos: customerReviewPhotos ?? this.customerReviewPhotos,
      customerReviewedAtLabel:
          customerReviewedAtLabel ?? this.customerReviewedAtLabel,
      partnerReviewReply: partnerReviewReply ?? this.partnerReviewReply,
      partnerReviewReplyAtLabel:
          partnerReviewReplyAtLabel ?? this.partnerReviewReplyAtLabel,
      warrantyClaimId: warrantyClaimId ?? this.warrantyClaimId,
      cancelReason: cancelReason ?? this.cancelReason,
      warrantyDays: warrantyDays,
      createdAtLabel: createdAtLabel,
      rebookFromOrderId: rebookFromOrderId,
    );
  }
}
