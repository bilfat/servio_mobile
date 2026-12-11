/// Sub-models for rich warranty & return case tracking (`CUST-24`, `CUST-25`).
class PaidWorkQuoteModel {
  const PaidWorkQuoteModel({
    required this.amountIdr,
    required this.description,
    this.customerApproved = false,
  });

  final int amountIdr;
  final String description;
  final bool customerApproved;

  PaidWorkQuoteModel copyWith({bool? customerApproved}) {
    return PaidWorkQuoteModel(
      amountIdr: amountIdr,
      description: description,
      customerApproved: customerApproved ?? this.customerApproved,
    );
  }
}

/// Service rework operational tracker (`ASSIGNED|ACCEPTED|OTW|IN_PROGRESS|DONE`).
class ReworkJobTrackerModel {
  const ReworkJobTrackerModel({
    required this.status,
    required this.schedule,
    required this.technicianName,
    required this.technicianPhone,
    this.completionNote,
    this.completionPhotoRef,
    this.jobTitle = 'Pengerjaan Ulang Garansi (Rp 0)',
  });

  final String status;
  final String schedule;
  final String technicianName;
  final String technicianPhone;
  final String? completionNote;
  final String? completionPhotoRef;
  final String jobTitle;

  ReworkJobTrackerModel copyWith({
    String? status,
    String? completionNote,
    String? completionPhotoRef,
  }) {
    return ReworkJobTrackerModel(
      status: status ?? this.status,
      schedule: schedule,
      technicianName: technicianName,
      technicianPhone: technicianPhone,
      completionNote: completionNote ?? this.completionNote,
      completionPhotoRef: completionPhotoRef ?? this.completionPhotoRef,
      jobTitle: jobTitle,
    );
  }
}

/// Warehouse physical package receipt summary after return arrival.
class WarehouseReceiptModel {
  const WarehouseReceiptModel({
    required this.receivedBy,
    required this.quantityReceived,
    required this.packageCondition,
  });

  final String receivedBy;
  final int quantityReceived;
  final String packageCondition;
}

/// Structured merchant / warehouse QC inspection outcome (`MATCHED|PARTIAL|MISMATCH`).
class QcInspectionModel {
  const QcInspectionModel({
    required this.outcome,
    required this.quantityApproved,
    required this.quantityInspected,
    required this.isSkuMatched,
    required this.inventoryDisposition,
    required this.conditionFound,
    this.inspectionNote,
  });

  final String outcome;
  final int quantityApproved;
  final int quantityInspected;
  final bool isSkuMatched;
  final String inventoryDisposition;
  final String conditionFound;
  final String? inspectionNote;
}

/// 3-component shipping expense allocation for physical returns.
class ShippingExpensesModel {
  const ShippingExpensesModel({
    this.initialShippingIdr = 0,
    this.returnShippingIdr = 0,
    this.replacementShippingIdr = 0,
    this.returnShippingStatus = 'DITANGGUNG_PENJUAL',
  });

  final int initialShippingIdr;
  final int returnShippingIdr;
  final int replacementShippingIdr;
  final String returnShippingStatus;

  ShippingExpensesModel copyWith({
    int? returnShippingIdr,
    String? returnShippingStatus,
  }) {
    return ShippingExpensesModel(
      initialShippingIdr: initialShippingIdr,
      returnShippingIdr: returnShippingIdr ?? this.returnShippingIdr,
      replacementShippingIdr: replacementShippingIdr,
      returnShippingStatus: returnShippingStatus ?? this.returnShippingStatus,
    );
  }
}

/// Physical return instructions, receipt, QC, and shipping allocation.
class PhysicalReturnInfoModel {
  const PhysicalReturnInfoModel({
    this.requiresPhysicalReturn = true,
    this.returnWaivedNote,
    this.returnAddress,
    this.recipientName,
    this.recipientPhone,
    this.packagingInstructions,
    this.shippingFeePayer = 'MERCHANT',
    this.warehouseReceipt,
    this.qcInspection,
    this.shippingExpenses,
  });

  final bool requiresPhysicalReturn;
  final String? returnWaivedNote;
  final String? returnAddress;
  final String? recipientName;
  final String? recipientPhone;
  final String? packagingInstructions;
  final String shippingFeePayer;
  final WarehouseReceiptModel? warehouseReceipt;
  final QcInspectionModel? qcInspection;
  final ShippingExpensesModel? shippingExpenses;

  PhysicalReturnInfoModel copyWith({
    ShippingExpensesModel? shippingExpenses,
  }) {
    return PhysicalReturnInfoModel(
      requiresPhysicalReturn: requiresPhysicalReturn,
      returnWaivedNote: returnWaivedNote,
      returnAddress: returnAddress,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
      packagingInstructions: packagingInstructions,
      shippingFeePayer: shippingFeePayer,
      warehouseReceipt: warehouseReceipt,
      qcInspection: qcInspection,
      shippingExpenses: shippingExpenses ?? this.shippingExpenses,
    );
  }
}

/// Replacement unit shipment logistics (`PREPARING|SHIPPED|DELIVERED`).
class ReplacementShipmentModel {
  const ReplacementShipmentModel({
    required this.courierName,
    this.trackingNumber,
    this.isGoSend = false,
    this.driverName,
    this.driverPhone,
    this.dispatchedAtLabel,
    this.shippingStatus = 'PREPARING',
    this.notes,
  });

  final String courierName;
  final String? trackingNumber;
  final bool isGoSend;
  final String? driverName;
  final String? driverPhone;
  final String? dispatchedAtLabel;
  final String shippingStatus;
  final String? notes;

  ReplacementShipmentModel copyWith({String? shippingStatus}) {
    return ReplacementShipmentModel(
      courierName: courierName,
      trackingNumber: trackingNumber,
      isGoSend: isGoSend,
      driverName: driverName,
      driverPhone: driverPhone,
      dispatchedAtLabel: dispatchedAtLabel,
      shippingStatus: shippingStatus ?? this.shippingStatus,
      notes: notes,
    );
  }
}

/// 3-step Finance refund breakdown & S-Pay settlement summary.
class RefundBreakdownModel {
  const RefundBreakdownModel({
    required this.productAmountIdr,
    this.approvedShippingAmountIdr = 0,
    this.feeAdjustmentIdr = 0,
    required this.totalRefundIdr,
    required this.refundReference,
    required this.statusNote,
    this.stepIndex = 0,
  });

  final int productAmountIdr;
  final int approvedShippingAmountIdr;
  final int feeAdjustmentIdr;
  final int totalRefundIdr;
  final String refundReference;
  final String statusNote;
  final int stepIndex;

  RefundBreakdownModel copyWith({
    int? stepIndex,
    String? statusNote,
  }) {
    return RefundBreakdownModel(
      productAmountIdr: productAmountIdr,
      approvedShippingAmountIdr: approvedShippingAmountIdr,
      feeAdjustmentIdr: feeAdjustmentIdr,
      totalRefundIdr: totalRefundIdr,
      refundReference: refundReference,
      statusNote: statusNote ?? this.statusNote,
      stepIndex: stepIndex ?? this.stepIndex,
    );
  }
}
