/// Recommendation status inside Sparepart Station (`D6–D8`).
enum WorkerRecommendationStatus {
  pending('Menunggu Persetujuan', 'PENDING'),
  approved('Disetujui Pelanggan', 'APPROVED'),
  declined('Ditolak Pelanggan', 'DECLINED'),
  ordered('Pesanan Diterbitkan', 'ORDERED');

  const WorkerRecommendationStatus(this.label, this.code);
  final String label;
  final String code;
}

/// Catalog product sold by an active partner store (`D4–D5`).
class WorkerPartnerProduct {
  const WorkerPartnerProduct({
    required this.id,
    required this.title,
    required this.sku,
    required this.category,
    required this.unitPrice,
    required this.stock,
    required this.merchantId,
    required this.merchantName,
    this.compatibilityTags = const <String>[],
  });

  final String id;
  final String title;
  final String sku;
  final String category;
  final int unitPrice;
  final int stock;
  final String merchantId;
  final String merchantName;
  final List<String> compatibilityTags;
}

/// Prepared or proposed provider-owned sparepart item (`D2`).
class WorkerProviderMaterialProposal {
  const WorkerProviderMaterialProposal({
    required this.id,
    required this.partName,
    required this.quantity,
    required this.unitPrice,
    required this.reason,
    required this.createdAtLabel,
  });

  final String id;
  final String partName;
  final int quantity;
  final int unitPrice;
  final String reason;
  final String createdAtLabel;
}

/// Product recommendation sent from Worker to Customer (`D6–D8`).
class WorkerProductRecommendation {
  const WorkerProductRecommendation({
    required this.id,
    required this.productId,
    required this.productTitle,
    required this.merchantId,
    required this.merchantName,
    required this.priceSnapshot,
    required this.reason,
    required this.compatibilityContext,
    required this.shippingEstimate,
    required this.status,
    required this.affiliatePoints,
    this.productOrderId,
    this.shipmentId,
  });

  final String id;
  final String productId;
  final String productTitle;
  final String merchantId;
  final String merchantName;
  final int priceSnapshot;
  final String reason;
  final String compatibilityContext;
  final String shippingEstimate;
  final WorkerRecommendationStatus status;
  final int affiliatePoints;
  final String? productOrderId;
  final String? shipmentId;

  WorkerProductRecommendation copyWith({
    WorkerRecommendationStatus? status,
    String? productOrderId,
    String? shipmentId,
  }) {
    return WorkerProductRecommendation(
      id: id,
      productId: productId,
      productTitle: productTitle,
      merchantId: merchantId,
      merchantName: merchantName,
      priceSnapshot: priceSnapshot,
      reason: reason,
      compatibilityContext: compatibilityContext,
      shippingEstimate: shippingEstimate,
      status: status ?? this.status,
      affiliatePoints: affiliatePoints,
      productOrderId: productOrderId ?? this.productOrderId,
      shipmentId: shipmentId ?? this.shipmentId,
    );
  }
}

/// Courier shipment projection linked to an assisted sparepart order (`D9–D10`).
class WorkerMerchantShipment {
  const WorkerMerchantShipment({
    required this.id,
    required this.orderId,
    required this.trackingCode,
    required this.courierName,
    required this.etaLabel,
    required this.currentStep,
  });

  final String id;
  final String orderId;
  final String trackingCode;
  final String courierName;
  final String etaLabel;
  /// 0: Menunggu Pickup, 1: Dalam Perjalanan, 2: Tiba di Lokasi, 3: Terpasang.
  final int currentStep;

  WorkerMerchantShipment copyWith({
    int? currentStep,
    String? etaLabel,
  }) {
    return WorkerMerchantShipment(
      id: id,
      orderId: orderId,
      trackingCode: trackingCode,
      courierName: courierName,
      etaLabel: etaLabel ?? this.etaLabel,
      currentStep: currentStep ?? this.currentStep,
    );
  }
}

/// Fallback sourcing outcome recorded under `D11`.
class WorkerSparepartFallbackRecord {
  const WorkerSparepartFallbackRecord({
    required this.typeCode,
    required this.title,
    required this.notes,
    this.alternativeProductTitle = '',
    required this.recordedAtLabel,
  });

  final String typeCode;
  final String title;
  final String notes;
  final String alternativeProductTitle;
  final String recordedAtLabel;
}

/// Per-job state container for the 7-tab Worker Sparepart Station.
class WorkerSparepartStationState {
  const WorkerSparepartStationState({
    this.providerMaterials = const <WorkerProviderMaterialProposal>[],
    this.recommendations = const <WorkerProductRecommendation>[],
    this.activeShipment,
    this.fallbackOutcome,
  });

  final List<WorkerProviderMaterialProposal> providerMaterials;
  final List<WorkerProductRecommendation> recommendations;
  final WorkerMerchantShipment? activeShipment;
  final WorkerSparepartFallbackRecord? fallbackOutcome;

  WorkerSparepartStationState copyWith({
    List<WorkerProviderMaterialProposal>? providerMaterials,
    List<WorkerProductRecommendation>? recommendations,
    WorkerMerchantShipment? activeShipment,
    WorkerSparepartFallbackRecord? fallbackOutcome,
  }) {
    return WorkerSparepartStationState(
      providerMaterials: providerMaterials ?? this.providerMaterials,
      recommendations: recommendations ?? this.recommendations,
      activeShipment: activeShipment ?? this.activeShipment,
      fallbackOutcome: fallbackOutcome ?? this.fallbackOutcome,
    );
  }
}
