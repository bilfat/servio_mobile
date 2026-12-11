import 'service_order_enums.dart';

/// Sparepart line item whose effective unit price becomes `0` when [source] is [SparepartSource.customerOwn].
class ServiceOrderSparepartItem {
  const ServiceOrderSparepartItem({
    required this.id,
    required this.name,
    required this.sku,
    required this.quantity,
    required this.baseUnitPrice,
    required this.source,
    this.specification,
    this.linkedProductId,
    this.notes,
  });

  final String id;
  final String name;
  final String sku;
  final int quantity;
  final int baseUnitPrice;
  final SparepartSource source;
  final String? specification;
  final String? linkedProductId;
  final String? notes;

  int get effectiveUnitPrice =>
      source == SparepartSource.customerOwn ? 0 : baseUnitPrice;

  int get lineTotal => effectiveUnitPrice * quantity;

  ServiceOrderSparepartItem copyWith({
    int? quantity,
    int? baseUnitPrice,
    SparepartSource? source,
    String? specification,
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
      specification: specification ?? this.specification,
      linkedProductId: linkedProductId ?? this.linkedProductId,
      notes: notes ?? this.notes,
    );
  }
}

/// Follow-up order draft created when mandatory spareparts are unavailable (`05B`).
class WorkerFollowUpDraftModel {
  const WorkerFollowUpDraftModel({
    required this.originalOrderId,
    required this.serviceId,
    required this.serviceTitle,
    required this.providerId,
    required this.providerName,
    required this.complaintSummary,
    required this.diagnosisSummary,
    this.damagePhotos = const <String>[],
    this.requiredSpareparts = const <ServiceOrderSparepartItem>[],
    this.savedAddressLabel = '',
    this.diagnosisPreviouslyPaid = true,
    this.draftId,
    this.status,
    this.activatedOrderId,
    this.eligibilityReason,
    this.recommendedDate,
    this.recommendedSlot,
    this.notes,
  });

  final String originalOrderId;
  final String serviceId;
  final String serviceTitle;
  final String providerId;
  final String providerName;
  final String complaintSummary;
  final String diagnosisSummary;
  final List<String> damagePhotos;
  final List<ServiceOrderSparepartItem> requiredSpareparts;
  final String savedAddressLabel;
  final bool diagnosisPreviouslyPaid;
  final String? draftId;
  final String? status;
  final String? activatedOrderId;
  final String? eligibilityReason;
  final String? recommendedDate;
  final String? recommendedSlot;
  final String? notes;
}

/// Single quality-test row in [ServiceOrderProof] (`CUST-15`).
class ProofTestedParameter {
  const ProofTestedParameter({
    required this.parameter,
    required this.value,
    required this.standard,
    this.passed = true,
  });

  final String parameter;
  final String value;
  final String standard;
  final bool passed;
}

/// Technician before-after completion proof & SOP verification record.
class ServiceOrderProof {
  const ServiceOrderProof({
    required this.summary,
    required this.testedParameters,
    required this.beforeLabels,
    required this.afterLabels,
    required this.sopChecked,
    required this.status,
    this.revisionNotes,
    this.usedSpareparts = const <ServiceOrderSparepartItem>[],
    this.customerSignedName,
    this.benchmarkTable = const <String>[],
  });

  final String summary;
  final List<ProofTestedParameter> testedParameters;
  final List<String> beforeLabels;
  final List<String> afterLabels;
  final List<String> sopChecked;
  final ProofReviewStatus status;
  final String? revisionNotes;
  final List<ServiceOrderSparepartItem> usedSpareparts;
  final String? customerSignedName;
  final List<String> benchmarkTable;

  ServiceOrderProof copyWith({
    String? summary,
    List<ProofTestedParameter>? testedParameters,
    List<String>? beforeLabels,
    List<String>? afterLabels,
    List<String>? sopChecked,
    ProofReviewStatus? status,
    String? revisionNotes,
    bool clearRevisionNotes = false,
    List<ServiceOrderSparepartItem>? usedSpareparts,
    String? customerSignedName,
    List<String>? benchmarkTable,
  }) {
    return ServiceOrderProof(
      summary: summary ?? this.summary,
      testedParameters: testedParameters ?? this.testedParameters,
      beforeLabels: beforeLabels ?? this.beforeLabels,
      afterLabels: afterLabels ?? this.afterLabels,
      sopChecked: sopChecked ?? this.sopChecked,
      status: status ?? this.status,
      revisionNotes: clearRevisionNotes
          ? null
          : (revisionNotes ?? this.revisionNotes),
      usedSpareparts: usedSpareparts ?? this.usedSpareparts,
      customerSignedName: customerSignedName ?? this.customerSignedName,
      benchmarkTable: benchmarkTable ?? this.benchmarkTable,
    );
  }
}

/// Line item inside a [QuotationModel] (`CUST-15`).
class QuotationLineItem {
  const QuotationLineItem({
    required this.label,
    required this.category,
    required this.quantity,
    required this.unitPrice,
  });

  final String label;
  final String category;
  final int quantity;
  final int unitPrice;

  int get total => quantity * unitPrice;
}

/// Customer quotation review model (`CUST-15`).
class QuotationModel {
  const QuotationModel({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.serviceTitle,
    required this.providerName,
    required this.surveySummary,
    required this.laborCost,
    required this.materialCost,
    required this.surveyFee,
    required this.surveyFeeDeduction,
    required this.status,
    required this.validUntil,
    required this.items,
    this.negoNote,
    this.rejectReason,
  });

  final String id;
  final String orderId;
  final String orderNumber;
  final String serviceTitle;
  final String providerName;
  final String surveySummary;
  final int laborCost;
  final int materialCost;
  final int surveyFee;
  final int surveyFeeDeduction;
  final QuotationStatus status;
  final DateTime validUntil;
  final List<QuotationLineItem> items;
  final String? negoNote;
  final String? rejectReason;

  int get grossAmount => laborCost + materialCost;

  int get finalPayableAmount {
    final val = grossAmount - surveyFeeDeduction;
    return val < 0 ? 0 : val;
  }

  QuotationModel copyWith({
    int? laborCost,
    int? materialCost,
    QuotationStatus? status,
    List<QuotationLineItem>? items,
    String? negoNote,
    String? rejectReason,
  }) {
    return QuotationModel(
      id: id,
      orderId: orderId,
      orderNumber: orderNumber,
      serviceTitle: serviceTitle,
      providerName: providerName,
      surveySummary: surveySummary,
      laborCost: laborCost ?? this.laborCost,
      materialCost: materialCost ?? this.materialCost,
      surveyFee: surveyFee,
      surveyFeeDeduction: surveyFeeDeduction,
      status: status ?? this.status,
      validUntil: validUntil,
      items: items ?? this.items,
      negoNote: negoNote ?? this.negoNote,
      rejectReason: rejectReason ?? this.rejectReason,
    );
  }
}

/// Customer work-proof review wrapper (`CUST-15`).
class ProofReviewModel {
  const ProofReviewModel({
    required this.id,
    required this.orderId,
    required this.orderNumber,
    required this.serviceTitle,
    required this.workerName,
    required this.providerName,
    required this.proof,
  });

  final String id;
  final String orderId;
  final String orderNumber;
  final String serviceTitle;
  final String workerName;
  final String providerName;
  final ServiceOrderProof proof;

  ProofReviewModel copyWith({ServiceOrderProof? proof}) {
    return ProofReviewModel(
      id: id,
      orderId: orderId,
      orderNumber: orderNumber,
      serviceTitle: serviceTitle,
      workerName: workerName,
      providerName: providerName,
      proof: proof ?? this.proof,
    );
  }
}
