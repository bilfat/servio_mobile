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
    this.quantity = 1,
  });

  final String id;
  final String title;
  final String description;
  final int price;
  final int estimatedMinutes;
  final int quantity;

  int get lineTotal => price * quantity;

  ServiceOrderWorkItem copyWith({
    String? title,
    String? description,
    int? price,
    int? estimatedMinutes,
    int? quantity,
  }) {
    return ServiceOrderWorkItem(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      quantity: quantity ?? this.quantity,
    );
  }
}

/// Versioned technician diagnosis & itemized cost proposal (`DiagnosisReviewModal`).
class ServiceOrderDiagnosis {
  const ServiceOrderDiagnosis({
    required this.version,
    required this.findings,
    required this.rootCause,
    this.recommendedActions = const <String>[],
    required this.damagePhotoLabels,
    required this.workItems,
    required this.spareparts,
    this.workerName,
    this.rejectReason,
  });

  final int version;
  final String findings;
  final String rootCause;
  final List<String> recommendedActions;
  final List<String> damagePhotoLabels;
  final List<ServiceOrderWorkItem> workItems;
  final List<ServiceOrderSparepartItem> spareparts;
  final String? workerName;
  final String? rejectReason;

  int get workSubtotal =>
      workItems.fold<int>(0, (sum, item) => sum + item.lineTotal);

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
    String? workerName,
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
      workerName: workerName ?? this.workerName,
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
    this.workerId,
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
    this.customerName,
    this.customerPhone,
    this.categoryName,
    this.subcategoryName,
    this.serviceMode,
    this.serviceThumbnailLabel,
    this.scheduleIsoDate,
    this.assignedAtLabel,
    this.responseDeadlineLabel,
    this.assignmentStatus,
    this.cancelledByName,
    this.cancelledAtLabel,
    this.refundAmountIdr,
    this.symptoms = const <String>[],
    this.followUpDraft,
    this.feeWorker,
    this.usedSpareparts = const <ServiceOrderSparepartItem>[],
    this.customerId,
    this.providerOwnerUserId,
    this.assignmentId,
    this.delayMinutes,
    this.delayReason,
    this.delayedAtLabel,
    this.destinationLat,
    this.destinationLng,
  });

  final String id;
  final String orderNumber;
  final ServiceOrderMainStatus mainStatus;
  final ServiceOrderSubStatus subStatus;
  final String serviceId;
  final String serviceTitle;
  final String providerId;
  final String providerName;
  final String? workerId;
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
  final String? customerName;
  final String? customerPhone;
  final String? categoryName;
  final String? subcategoryName;
  final String? serviceMode;
  final String? serviceThumbnailLabel;
  final String? scheduleIsoDate;
  final String? assignedAtLabel;
  final String? responseDeadlineLabel;
  final String? assignmentStatus;
  final String? cancelledByName;
  final String? cancelledAtLabel;
  final int? refundAmountIdr;
  final List<String> symptoms;
  final WorkerFollowUpDraftModel? followUpDraft;
  final int? feeWorker;
  final List<ServiceOrderSparepartItem> usedSpareparts;
  final String? customerId;
  final String? providerOwnerUserId;
  final String? assignmentId;
  final int? delayMinutes;
  final String? delayReason;
  final String? delayedAtLabel;
  final double? destinationLat;
  final double? destinationLng;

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
    String? workerId,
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
    String? customerName,
    String? customerPhone,
    String? categoryName,
    String? subcategoryName,
    String? serviceMode,
    String? serviceThumbnailLabel,
    String? scheduleIsoDate,
    String? assignedAtLabel,
    String? responseDeadlineLabel,
    String? assignmentStatus,
    String? cancelledByName,
    String? cancelledAtLabel,
    int? refundAmountIdr,
    List<String>? symptoms,
    WorkerFollowUpDraftModel? followUpDraft,
    bool clearFollowUpDraft = false,
    int? feeWorker,
    List<ServiceOrderSparepartItem>? usedSpareparts,
    String? customerId,
    String? providerOwnerUserId,
    String? assignmentId,
    int? delayMinutes,
    String? delayReason,
    String? delayedAtLabel,
    bool clearDelay = false,
    double? destinationLat,
    double? destinationLng,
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
      workerId: workerId ?? this.workerId,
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
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      categoryName: categoryName ?? this.categoryName,
      subcategoryName: subcategoryName ?? this.subcategoryName,
      serviceMode: serviceMode ?? this.serviceMode,
      serviceThumbnailLabel:
          serviceThumbnailLabel ?? this.serviceThumbnailLabel,
      scheduleIsoDate: scheduleIsoDate ?? this.scheduleIsoDate,
      assignedAtLabel: assignedAtLabel ?? this.assignedAtLabel,
      responseDeadlineLabel:
          responseDeadlineLabel ?? this.responseDeadlineLabel,
      assignmentStatus: assignmentStatus ?? this.assignmentStatus,
      cancelledByName: cancelledByName ?? this.cancelledByName,
      cancelledAtLabel: cancelledAtLabel ?? this.cancelledAtLabel,
      refundAmountIdr: refundAmountIdr ?? this.refundAmountIdr,
      symptoms: symptoms ?? this.symptoms,
      followUpDraft: clearFollowUpDraft
          ? null
          : (followUpDraft ?? this.followUpDraft),
      feeWorker: feeWorker ?? this.feeWorker,
      usedSpareparts: usedSpareparts ?? this.usedSpareparts,
      customerId: customerId ?? this.customerId,
      providerOwnerUserId: providerOwnerUserId ?? this.providerOwnerUserId,
      assignmentId: assignmentId ?? this.assignmentId,
      delayMinutes: clearDelay ? null : (delayMinutes ?? this.delayMinutes),
      delayReason: clearDelay ? null : (delayReason ?? this.delayReason),
      delayedAtLabel:
          clearDelay ? null : (delayedAtLabel ?? this.delayedAtLabel),
      destinationLat: destinationLat ?? this.destinationLat,
      destinationLng: destinationLng ?? this.destinationLng,
    );
  }
}
