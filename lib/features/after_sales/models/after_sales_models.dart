export 'after_sales_case_models.dart';
export 'after_sales_enums.dart';
import 'after_sales_case_models.dart';
import 'after_sales_enums.dart';

/// Active or historical warranty certificate attached to a completed service/product order (`CUST-24`).
class WarrantyCardModel {
  const WarrantyCardModel({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.title,
    required this.partnerId,
    required this.partnerName,
    required this.category,
    required this.validUntilLabel,
    required this.remainingDays,
    required this.quantity,
    required this.termsSummary,
    this.technicianName,
    this.diagnosisSummary,
    this.isActive = true,
    this.hasClaimHistory = false,
    this.orderedAtLabel = '',
    this.completedAtLabel = '',
    this.unitPriceIdr = 0,
    this.coverageItems = const <String>[],
    this.exclusionItems = const <String>[],
    this.needsActivation = false,
    this.itemImageLabel,
  });

  final String id;
  final String orderId;
  final String orderNumber;
  final String title;
  final String partnerId;
  final String partnerName;
  final AfterSalesCategory category;
  final String validUntilLabel;
  final int remainingDays;
  final int quantity;
  final String termsSummary;
  final String? technicianName;
  final String? diagnosisSummary;
  final bool isActive;
  final bool hasClaimHistory;
  final String orderedAtLabel;
  final String completedAtLabel;
  final int unitPriceIdr;
  final List<String> coverageItems;
  final List<String> exclusionItems;
  final bool needsActivation;
  final String? itemImageLabel;

  WarrantyCardModel copyWith({
    bool? isActive,
    bool? hasClaimHistory,
    bool? needsActivation,
    String? validUntilLabel,
    int? remainingDays,
  }) {
    return WarrantyCardModel(
      id: id,
      orderId: orderId,
      orderNumber: orderNumber,
      title: title,
      partnerId: partnerId,
      partnerName: partnerName,
      category: category,
      validUntilLabel: validUntilLabel ?? this.validUntilLabel,
      remainingDays: remainingDays ?? this.remainingDays,
      quantity: quantity,
      termsSummary: termsSummary,
      technicianName: technicianName,
      diagnosisSummary: diagnosisSummary,
      isActive: isActive ?? this.isActive,
      hasClaimHistory: hasClaimHistory ?? this.hasClaimHistory,
      orderedAtLabel: orderedAtLabel,
      completedAtLabel: completedAtLabel,
      unitPriceIdr: unitPriceIdr,
      coverageItems: coverageItems,
      exclusionItems: exclusionItems,
      needsActivation: needsActivation ?? this.needsActivation,
      itemImageLabel: itemImageLabel,
    );
  }
}

/// Interactive step node inside `ClaimProgressTimeline` (`CUST-24`).
class ClaimTimelineStep {
  const ClaimTimelineStep({
    required this.title,
    required this.actorLabel,
    required this.timestampLabel,
    required this.note,
    required this.isCompleted,
    this.isCurrent = false,
  });

  final String title;
  final String actorLabel;
  final String timestampLabel;
  final String note;
  final bool isCompleted;
  final bool isCurrent;
}

/// Alternative solution offered by partner awaiting customer Accept/Decline.
class SolutionProposalModel {
  const SolutionProposalModel({
    required this.id,
    required this.proposedSolution,
    required this.partnerNote,
    required this.proposedAmountIdr,
    this.customerDecision,
  });

  final String id;
  final ClaimSolutionType proposedSolution;
  final String partnerNote;
  final int proposedAmountIdr;
  final String? customerDecision;

  SolutionProposalModel copyWith({String? customerDecision}) {
    return SolutionProposalModel(
      id: id,
      proposedSolution: proposedSolution,
      partnerNote: partnerNote,
      proposedAmountIdr: proposedAmountIdr,
      customerDecision: customerDecision ?? this.customerDecision,
    );
  }
}

/// Warranty or standalone return case tracked on `/warranties` and `/warranties/:id`.
class WarrantyClaimCaseModel {
  const WarrantyClaimCaseModel({
    required this.id,
    required this.caseNumber,
    required this.warrantyId,
    required this.orderId,
    required this.orderNumber,
    required this.itemTitle,
    required this.partnerName,
    required this.category,
    required this.status,
    required this.chosenSolution,
    required this.selectedReason,
    required this.description,
    required this.claimedQuantity,
    required this.claimAmountIdr,
    this.isSlaOverdue = false,
    this.slaCountdownLabel = 'Menunggu tanggapan mitra',
    this.escalatedToSupport = false,
    this.evidencePhotos = const <String>[],
    this.timelineSteps = const <ClaimTimelineStep>[],
    this.proposal,
    this.returnCourierName,
    this.returnTrackingNumber,
    this.returnClaimedFee = 0,
    this.returnShippingReceiptRef,
    this.returnFeeProofRef,
    this.returnCustomerNotes,
    this.replacementTrackingCode,
    this.linkedOrderRoute,
    this.rejectionReason,
    this.supportReportReason,
    this.paidWorkQuote,
    this.reworkJobInfo,
    this.physicalReturnInfo,
    this.replacementShipment,
    this.refundBreakdown,
  });

  final String id;
  final String caseNumber;
  final String? warrantyId;
  final String orderId;
  final String orderNumber;
  final String itemTitle;
  final String partnerName;
  final AfterSalesCategory category;
  final AfterSalesMainStatus status;
  final ClaimSolutionType chosenSolution;
  final String selectedReason;
  final String description;
  final int claimedQuantity;
  final int claimAmountIdr;
  final bool isSlaOverdue;
  final String slaCountdownLabel;
  final bool escalatedToSupport;
  final List<String> evidencePhotos;
  final List<ClaimTimelineStep> timelineSteps;
  final SolutionProposalModel? proposal;
  final String? returnCourierName;
  final String? returnTrackingNumber;
  final int returnClaimedFee;
  final String? returnShippingReceiptRef;
  final String? returnFeeProofRef;
  final String? returnCustomerNotes;
  final String? replacementTrackingCode;
  final String? linkedOrderRoute;
  final String? rejectionReason;
  final String? supportReportReason;
  final PaidWorkQuoteModel? paidWorkQuote;
  final ReworkJobTrackerModel? reworkJobInfo;
  final PhysicalReturnInfoModel? physicalReturnInfo;
  final ReplacementShipmentModel? replacementShipment;
  final RefundBreakdownModel? refundBreakdown;

  WarrantyClaimCaseModel copyWith({
    AfterSalesMainStatus? status,
    ClaimSolutionType? chosenSolution,
    int? claimAmountIdr,
    bool? escalatedToSupport,
    List<String>? evidencePhotos,
    List<ClaimTimelineStep>? timelineSteps,
    SolutionProposalModel? proposal,
    String? returnCourierName,
    String? returnTrackingNumber,
    int? returnClaimedFee,
    String? returnShippingReceiptRef,
    String? returnFeeProofRef,
    String? returnCustomerNotes,
    String? supportReportReason,
    PaidWorkQuoteModel? paidWorkQuote,
    ReworkJobTrackerModel? reworkJobInfo,
    PhysicalReturnInfoModel? physicalReturnInfo,
    ReplacementShipmentModel? replacementShipment,
    RefundBreakdownModel? refundBreakdown,
  }) {
    return WarrantyClaimCaseModel(
      id: id,
      caseNumber: caseNumber,
      warrantyId: warrantyId,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      partnerName: partnerName,
      category: category,
      status: status ?? this.status,
      chosenSolution: chosenSolution ?? this.chosenSolution,
      selectedReason: selectedReason,
      description: description,
      claimedQuantity: claimedQuantity,
      claimAmountIdr: claimAmountIdr ?? this.claimAmountIdr,
      isSlaOverdue: isSlaOverdue,
      slaCountdownLabel: slaCountdownLabel,
      escalatedToSupport: escalatedToSupport ?? this.escalatedToSupport,
      evidencePhotos: evidencePhotos ?? this.evidencePhotos,
      timelineSteps: timelineSteps ?? this.timelineSteps,
      proposal: proposal ?? this.proposal,
      returnCourierName: returnCourierName ?? this.returnCourierName,
      returnTrackingNumber: returnTrackingNumber ?? this.returnTrackingNumber,
      returnClaimedFee: returnClaimedFee ?? this.returnClaimedFee,
      returnShippingReceiptRef:
          returnShippingReceiptRef ?? this.returnShippingReceiptRef,
      returnFeeProofRef: returnFeeProofRef ?? this.returnFeeProofRef,
      returnCustomerNotes: returnCustomerNotes ?? this.returnCustomerNotes,
      replacementTrackingCode: replacementTrackingCode,
      linkedOrderRoute: linkedOrderRoute,
      rejectionReason: rejectionReason,
      supportReportReason: supportReportReason ?? this.supportReportReason,
      paidWorkQuote: paidWorkQuote ?? this.paidWorkQuote,
      reworkJobInfo: reworkJobInfo ?? this.reworkJobInfo,
      physicalReturnInfo: physicalReturnInfo ?? this.physicalReturnInfo,
      replacementShipment: replacementShipment ?? this.replacementShipment,
      refundBreakdown: refundBreakdown ?? this.refundBreakdown,
    );
  }
}

/// Output of `/returns/new` return eligibility evaluation (`CUST-25`).
class ReturnEligibilityResult {
  const ReturnEligibilityResult({
    required this.verdict,
    required this.remainingWindowDays,
    required this.eligibleQuota,
    required this.evidenceRequirements,
    this.suggestWarrantyDiversion = false,
    this.orderItemId = 'item-01',
    this.policySource = 'Kebijakan Retur Standar Servio',
    this.returnWindowDays = 7,
    this.eligibleUntilLabel = '7 hari pasca diterima',
    this.requestedQuantity = 1,
    this.remainingQuantity = 1,
    this.totalPurchasedQuantity = 2,
    this.evidenceRequirementCode = 'EVIDENCE_REQUIRED',
    this.evidenceRequirementLabel = 'Wajib Video Unboxing & Foto',
  });

  final ReturnEligibilityVerdict verdict;
  final int remainingWindowDays;
  final int eligibleQuota;
  final List<String> evidenceRequirements;
  final bool suggestWarrantyDiversion;
  final String orderItemId;
  final String policySource;
  final int returnWindowDays;
  final String eligibleUntilLabel;
  final int requestedQuantity;
  final int remainingQuantity;
  final int totalPurchasedQuantity;
  final String evidenceRequirementCode;
  final String evidenceRequirementLabel;

  bool get canReturn =>
      verdict == ReturnEligibilityVerdict.eligible ||
      verdict == ReturnEligibilityVerdict.partiallyEligible ||
      verdict == ReturnEligibilityVerdict.requiresReview;
}

/// Physical product return shipment record (`/returns/:returnId`, `CUST-25`).
class ReturnShipmentModel {
  const ReturnShipmentModel({
    required this.id,
    required this.returnNumber,
    required this.orderId,
    required this.orderNumber,
    required this.itemTitle,
    required this.status,
    required this.warehouseAddress,
    required this.refundAmount,
    required this.qcSummary,
    this.courierName,
    this.trackingNumber,
    this.financeStatusLabel = 'Menunggu Inspeksi QC',
    this.reason,
    this.description,
    this.claimedFee = 0,
    this.shippingReceiptRef,
    this.feeProofRef,
    this.customerNotes,
    this.rejectionReason,
    this.inventoryDisposition,
    this.conditionFound,
    this.resolutionType,
    this.refundDestination,
    this.warehouseReceipt,
    this.qcInspection,
    this.shippingExpenses,
  });

  final String id;
  final String returnNumber;
  final String orderId;
  final String orderNumber;
  final String itemTitle;
  final ReturnShipmentStatus status;
  final String warehouseAddress;
  final int refundAmount;
  final String qcSummary;
  final String? courierName;
  final String? trackingNumber;
  final String financeStatusLabel;
  final String? reason;
  final String? description;
  final int claimedFee;
  final String? shippingReceiptRef;
  final String? feeProofRef;
  final String? customerNotes;
  final String? rejectionReason;
  final String? inventoryDisposition;
  final String? conditionFound;
  final String? resolutionType;
  final String? refundDestination;
  final WarehouseReceiptModel? warehouseReceipt;
  final QcInspectionModel? qcInspection;
  final ShippingExpensesModel? shippingExpenses;

  ReturnShipmentModel copyWith({
    ReturnShipmentStatus? status,
    String? courierName,
    String? trackingNumber,
    String? financeStatusLabel,
    int? claimedFee,
    String? shippingReceiptRef,
    String? feeProofRef,
    String? customerNotes,
    ShippingExpensesModel? shippingExpenses,
  }) {
    return ReturnShipmentModel(
      id: id,
      returnNumber: returnNumber,
      orderId: orderId,
      orderNumber: orderNumber,
      itemTitle: itemTitle,
      status: status ?? this.status,
      warehouseAddress: warehouseAddress,
      refundAmount: refundAmount,
      qcSummary: qcSummary,
      courierName: courierName ?? this.courierName,
      trackingNumber: trackingNumber ?? this.trackingNumber,
      financeStatusLabel: financeStatusLabel ?? this.financeStatusLabel,
      reason: reason,
      description: description,
      claimedFee: claimedFee ?? this.claimedFee,
      shippingReceiptRef: shippingReceiptRef ?? this.shippingReceiptRef,
      feeProofRef: feeProofRef ?? this.feeProofRef,
      customerNotes: customerNotes ?? this.customerNotes,
      rejectionReason: rejectionReason,
      inventoryDisposition: inventoryDisposition,
      conditionFound: conditionFound,
      resolutionType: resolutionType,
      refundDestination: refundDestination,
      warehouseReceipt: warehouseReceipt,
      qcInspection: qcInspection,
      shippingExpenses: shippingExpenses ?? this.shippingExpenses,
    );
  }
}

/// Three-party mediation message inside `ComplaintMediationScreen` (`CUST-26`).
class DisputeMessageItem {
  const DisputeMessageItem({
    required this.senderRoleLabel,
    required this.senderName,
    required this.message,
    required this.timeLabel,
    this.photoLabels = const <String>[],
  });

  final String senderRoleLabel;
  final String senderName;
  final String message;
  final String timeLabel;
  final List<String> photoLabels;
}

/// Dispute & mediation case (`/complaints/:caseId`, `CUST-26`).
class DisputeCaseModel {
  const DisputeCaseModel({
    required this.id,
    required this.caseNumber,
    required this.orderId,
    required this.orderNumber,
    required this.title,
    required this.requestedSolution,
    required this.status,
    required this.escrowHeldAmount,
    required this.csRecommendation,
    required this.messages,
    this.reason = '',
    this.customerName = 'Rina Pelanggan',
    this.providerName = 'Sejuk Jaya Teknik',
    this.appealReason,
    this.appealSlaNote,
  });

  final String id;
  final String caseNumber;
  final String orderId;
  final String orderNumber;
  final String title;
  final String requestedSolution;
  final DisputeCaseStatus status;
  final int escrowHeldAmount;
  final String csRecommendation;
  final List<DisputeMessageItem> messages;
  final String reason;
  final String customerName;
  final String providerName;
  final String? appealReason;
  final String? appealSlaNote;

  DisputeCaseModel copyWith({
    DisputeCaseStatus? status,
    List<DisputeMessageItem>? messages,
    String? appealReason,
    String? appealSlaNote,
  }) {
    return DisputeCaseModel(
      id: id,
      caseNumber: caseNumber,
      orderId: orderId,
      orderNumber: orderNumber,
      title: title,
      requestedSolution: requestedSolution,
      status: status ?? this.status,
      escrowHeldAmount: escrowHeldAmount,
      csRecommendation: csRecommendation,
      messages: messages ?? this.messages,
      reason: reason,
      customerName: customerName,
      providerName: providerName,
      appealReason: appealReason ?? this.appealReason,
      appealSlaNote: appealSlaNote ?? this.appealSlaNote,
    );
  }
}

/// Permanent 1x multi-target rating & review record (`/reviews/:orderId`, `CUST-26`).
class OrderReviewRecordModel {
  const OrderReviewRecordModel({
    required this.orderId,
    required this.orderNumber,
    required this.title,
    required this.partnerName,
    this.technicianName,
    required this.isServiceOrder,
    this.isSubmitted = false,
    this.itemRating = 0,
    this.partnerRating = 0,
    this.technicianRating = 0,
    this.selectedTags = const <String>[],
    this.comment = '',
    this.photoLabels = const <String>[],
    this.partnerReply,
    this.orderedAtLabel = '18 Nov 2026',
    this.submittedAtLabel = '',
  });

  final String orderId;
  final String orderNumber;
  final String title;
  final String partnerName;
  final String? technicianName;
  final bool isServiceOrder;
  final bool isSubmitted;
  final int itemRating;
  final int partnerRating;
  final int technicianRating;
  final List<String> selectedTags;
  final String comment;
  final List<String> photoLabels;
  final String? partnerReply;
  final String orderedAtLabel;
  final String submittedAtLabel;

  OrderReviewRecordModel copyWith({
    bool? isSubmitted,
    int? itemRating,
    int? partnerRating,
    int? technicianRating,
    List<String>? selectedTags,
    String? comment,
    List<String>? photoLabels,
    String? submittedAtLabel,
  }) {
    return OrderReviewRecordModel(
      orderId: orderId,
      orderNumber: orderNumber,
      title: title,
      partnerName: partnerName,
      technicianName: technicianName,
      isServiceOrder: isServiceOrder,
      isSubmitted: isSubmitted ?? this.isSubmitted,
      itemRating: itemRating ?? this.itemRating,
      partnerRating: partnerRating ?? this.partnerRating,
      technicianRating: technicianRating ?? this.technicianRating,
      selectedTags: selectedTags ?? this.selectedTags,
      comment: comment ?? this.comment,
      photoLabels: photoLabels ?? this.photoLabels,
      partnerReply: partnerReply,
      orderedAtLabel: orderedAtLabel,
      submittedAtLabel: submittedAtLabel ?? this.submittedAtLabel,
    );
  }
}
