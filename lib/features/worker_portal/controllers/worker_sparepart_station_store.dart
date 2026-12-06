import '../../../data/mock/mock_worker_sparepart_data.dart';
import '../models/worker_sparepart_models.dart';

/// Isolated state store for the 7-tab Worker Sparepart Station (`D1–D11`).
class WorkerSparepartStationStore {
  final Map<String, WorkerSparepartStationState> _stationByJob =
      <String, WorkerSparepartStationState>{};
  final List<WorkerPartnerProduct> partnerCatalog =
      MockWorkerSparepartData.createPartnerCatalog();

  WorkerSparepartStationState stationForJob(String jobId) {
    final key = jobId.trim();
    return _stationByJob[key] ??=
        MockWorkerSparepartData.createInitialStationState(key);
  }

  void addProviderMaterial(
    String jobId, {
    required String partName,
    required int quantity,
    required int unitPrice,
    required String reason,
  }) {
    final key = jobId.trim();
    final state = stationForJob(key);
    final updatedList = List<WorkerProviderMaterialProposal>.from(
      state.providerMaterials,
    )..add(
      WorkerProviderMaterialProposal(
        id: 'pm-${DateTime.now().millisecondsSinceEpoch}',
        partName: partName.trim(),
        quantity: quantity < 1 ? 1 : quantity,
        unitPrice: unitPrice < 0 ? 0 : unitPrice,
        reason: reason.trim(),
        createdAtLabel: 'Baru diajukan',
      ),
    );
    _stationByJob[key] = state.copyWith(providerMaterials: updatedList);
  }

  void submitPartRecommendation(
    String jobId, {
    required WorkerPartnerProduct product,
    required String reason,
  }) {
    final key = jobId.trim();
    final state = stationForJob(key);
    final nextRec = WorkerProductRecommendation(
      id: 'rec-${DateTime.now().millisecondsSinceEpoch}',
      productId: product.id,
      productTitle: product.title,
      merchantId: product.merchantId,
      merchantName: product.merchantName,
      priceSnapshot: product.unitPrice,
      reason: reason.trim(),
      compatibilityContext:
          'Kompatibel terverifikasi untuk unit pelanggan di lokasi.',
      shippingEstimate: 'Instan Courier (1–2 Jam)',
      status: WorkerRecommendationStatus.pending,
      affiliatePoints: MockWorkerSparepartData.calculateAffiliatePoints(
        product.unitPrice,
      ),
    );
    _stationByJob[key] = state.copyWith(
      recommendations: [nextRec, ...state.recommendations],
    );
  }

  void simulateRecommendationDecision(
    String jobId,
    String recId, {
    required bool approved,
  }) {
    final key = jobId.trim();
    final state = stationForJob(key);
    final updated = state.recommendations.map((rec) {
      if (rec.id != recId) return rec;
      return rec.copyWith(
        status: approved
            ? WorkerRecommendationStatus.approved
            : WorkerRecommendationStatus.declined,
      );
    }).toList();
    _stationByJob[key] = state.copyWith(recommendations: updated);
  }

  String confirmCustomerHandoff(String jobId, String recId) {
    final key = jobId.trim();
    final state = stationForJob(key);
    final seq = _stationByJob.length + state.recommendations.length + 101;
    final orderId = 'PO-MCH-$seq';
    final shipmentId = 'SHP-$seq';
    final updated = state.recommendations.map((rec) {
      if (rec.id != recId) return rec;
      return rec.copyWith(
        status: WorkerRecommendationStatus.ordered,
        productOrderId: orderId,
        shipmentId: shipmentId,
      );
    }).toList();
    final shipment = WorkerMerchantShipment(
      id: shipmentId,
      orderId: orderId,
      trackingCode: 'SRV-INSTAN-$seq',
      courierName: 'Kurir Instan Servio Mitra',
      etaLabel: 'Estimasi tiba 35 menit',
      currentStep: 1,
    );
    _stationByJob[key] = state.copyWith(
      recommendations: updated,
      activeShipment: shipment,
    );
    return orderId;
  }

  void markShipmentInstalled(String jobId) {
    final key = jobId.trim();
    final state = stationForJob(key);
    final shipment = state.activeShipment;
    if (shipment == null) return;
    _stationByJob[key] = state.copyWith(
      activeShipment: shipment.copyWith(
        currentStep: 3,
        etaLabel: 'Selesai diterima & terpasang di lokasi',
      ),
    );
  }

  void submitSparepartFallback(
    String jobId, {
    required String typeCode,
    required String title,
    required String notes,
    String alternativeProductTitle = '',
  }) {
    final key = jobId.trim();
    final state = stationForJob(key);
    _stationByJob[key] = state.copyWith(
      fallbackOutcome: WorkerSparepartFallbackRecord(
        typeCode: typeCode,
        title: title,
        notes: notes.trim().isEmpty
            ? 'Opsi alternatif pengadaan dicatat oleh teknisi.'
            : notes.trim(),
        alternativeProductTitle: alternativeProductTitle.trim(),
        recordedAtLabel: 'Baru saja',
      ),
    );
  }

  void clear() {
    _stationByJob.clear();
  }
}
